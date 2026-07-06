module Content exposing (..)

import Http
import Html exposing (Html, text, div)
import Html.Attributes
import Yaml.Decode exposing (Decoder, list, field, map8, string, fromString, bool, maybe)
import Json.Encode as Encode 
import Task
import Process
import Browser.Dom as Dom

import Components.EmptyElement as EmptyElement
import Api exposing (fetch)
import Common exposing (metaFilename)


type alias Meta =
    { title: String
    , date: String
    , description: String 
    , link: String
    , tags: List String
    , status: Maybe String
    , slug : String
    , toc: Maybe Bool
    }
    
type LoadingState  = LoadingContent | LoadingMeta | PrepareContent | Ready
type Page = Projects | Blog | Notes | Other
type alias Model =
    { state : LoadingState
    , metas : List Meta
    , source : String
    , slug : String
    , query : String
    , raw : Maybe String
    , dom : Html Msg
    , fragment : String
    , page : Page
    , toc : Maybe (Html Msg)
    }

-- init
-- On initalization fetches metadata and loads content if
-- slug and query are obtained from the url
init : String -> String -> String -> String -> Page -> (Model, Cmd Msg)
init  path filename query fragment page =
    ( Model
         LoadingMeta
         []
         path
         filename
         query
         Nothing
         EmptyElement.view
         fragment
         page
         Nothing
    , fetch GotMetas (path ++ metaFilename)
    )

type Msg
    = GotContent String
    | GotToc String String
    | GotMetas String
    | FetchContent String String
    | DoEmbed String
    | DoScroll (Html Msg)
    | NoOp String

update : Msg -> Model -> (Model, Cmd Msg)
update msg model =
    case msg of
        GotMetas str ->
            let
                metas = parseMeta str
                ( loadingState, fetchCmd ) = case model.slug of
                                                "" ->
                                                    ( Ready, Cmd.none )
                                                slug ->
                                                    ( LoadingContent
                                                    , Task.perform
                                                        (\(r, s) -> FetchContent r s)
                                                        (Task.succeed (slug, model.query))
                                                    )
            in
            ( { model | state = loadingState
              , metas = metas
              , raw = Nothing
              }
            , fetchCmd
            )

        GotContent str ->
            ( { model | raw = Just str, state = PrepareContent }
            , Task.perform DoEmbed (Task.succeed str)
            )
        GotToc slug tocRaw
            -> if model.slug /= slug then
                   ( { model | toc = Nothing }, Cmd.none )
               else
                   ( { model | toc = Just ( Html.node "embed-matter"
                                                [ Html.Attributes.property "content" (Encode.string tocRaw) ] []
                                          )
                     }
                   , Cmd.none
                   )

        DoEmbed str ->
            let
                dom = Html.node "embed-matter"
                                [ Html.Attributes.property "content" (Encode.string str) ]
                                []
            in
                ( model
                , Task.perform DoScroll (Task.succeed dom)
                )

        FetchContent slug query ->
            let
                -- get 'slug's meta data
                contentMeta = selectMeta slug model.metas
                -- if query contains file extension dont add one
                hasExt = String.split "." query
                         |> List.length
                         |> (<) 1
                hasToc = Maybe.withDefault False (Maybe.andThen (.toc) contentMeta)
            in
                
                -- at times the app refreshes when trying to fetch remote content thus we need to check
                -- the metas are not lost or fetch them if so
                if List.length model.metas == 0 then
                    ( { model | slug = slug, query = query },  fetch GotMetas (model.source ++ metaFilename))
                else
                    ( { model | state = LoadingContent, slug = slug, query = query, toc = if model.slug /= slug then Nothing else model.toc }
                    , if slug == "" || (model.slug == slug && model.query == query && model.raw /= Nothing) then
                        Task.perform GotContent (Task.succeed <| Maybe.withDefault "" model.raw)
                    else
                        Cmd.batch [ fetch GotContent (model.source ++ slug ++ (if query /= "" then "/" ++ query else "" ) ++ if hasExt then "" else ".html")
                                  , if hasToc then
                                        fetch (GotToc slug) (model.source ++ "toc/" ++ slug ++ (if query /= "" then "/" ++ query else "" ) ++ if hasExt then "" else ".html")
                                    else
                                        Cmd.none
                                  ]
                    )

        DoScroll dom ->
            let
                handleScroll result =
                    case result of
                        Ok _ ->
                            NoOp "Ok"

                        Err (Dom.NotFound s) ->
                            NoOp s

                scrollCmd =
                    case model.fragment of
                        "" ->
                            Cmd.none

                        f ->
                            toHeadingViewport handleScroll f
            in
            ( { model | state = Ready, dom = dom }
            , scrollCmd
            )

        _ ->
            ( model, Cmd.none )

getOrCreate : String -> String -> String -> String -> Page -> Maybe Model -> (Model, Cmd Msg)
getOrCreate source slug query fragment page maybeModel =
    let
        ( model, cmd ) = init source slug query fragment page 
    in
        case maybeModel of
            Nothing
                -> ( model, cmd )
            Just oldModel
                -> if oldModel.page == page then
                       update (FetchContent slug query)
                              { oldModel | fragment = fragment
                              , metas = oldModel.metas
                              }
                   else
                       ( model, cmd )
                   
    

computeMetas : String -> String -> List Meta -> List Meta
computeMetas slug query metas
    = case ( slug, query ) of
          ( _, "" )
              -> metas
          ( "", q )
              -> metas
                    |> List.filter (List.member q << .tags)
          _
              -> metas

selectMeta : String -> List Meta -> Maybe Meta
selectMeta key metas
    = metas
      |> List.filter (\x -> x.slug == key || x.slug == key ++ "/index")
      |> List.head

isNewContent : String -> String -> Model -> Bool
isNewContent slug query model =
    (slug == model.slug) && (query == model.query) 

toHeadingViewport : (Result Dom.Error () -> msg) -> String -> Cmd msg
toHeadingViewport f fragment =
    -- change the browser viewport to the viewport of the heading
    -- with the id fragment using Browser.Dom
    Dom.getElement fragment
        |> Task.andThen (\el -> Dom.setViewport 0 el.element.y)
        |> Task.attempt f
            
decodeMeta : Decoder Meta
decodeMeta =
    map8 Meta
        (field "title" string)
        (field "date" string)
        (field "description" string)
        (field "resname" string)
        (field "tags" (list string))
        (maybe (field "status" string))
        (field "slug" string)
        (maybe (field "toc" bool))

decodeMetas : Decoder (List Meta)
decodeMetas = (list decodeMeta)
                   
-- expects YAML tree of list of Meta
parseMeta : String -> List Meta
parseMeta ymlStr =
    let
       resYml = fromString decodeMetas ymlStr 
    in
        case resYml of
            Ok res
                -> res
            Err _
                -> []
    
-- port requestResource : String -> Cmd msg port readResource : (String -> msg) -> Sub msg
