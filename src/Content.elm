module Content exposing (..)

import Http
import Html exposing (Html, text, div)
import Html.Attributes
import Html.Parser as HtmlParser
import Yaml.Decode exposing (Decoder, list, field, map8, string, fromString, bool, maybe)
import Json.Encode as Encode 
import Task
import Process
import Browser.Dom as Dom

import Components.EmptyElement as EmptyElement
import Api exposing (fetch)


type alias Meta =
    { title: String
    , date: String
    , description: String 
    , link: String
    , tags: List String
    , status: String
    , slug : String
    , paginate: Maybe Bool
    }
    
type LoadingState  = LoadingContent | LoadingMeta | PrepareContent | Ready
type Page = Projects | Blog | Other
type alias Model =
    { state : LoadingState
    , meta : Maybe (List Meta)
    , source : String
    , slug : String
    , query : String
    , raw : Maybe String
    , dom : Html Msg
    , fragment : String
    , page : Page
    , paginate : Bool
    }

metaFilename : String
metaFilename = "index_meta.yaml"

init : String -> String -> String -> String -> Page -> (Model, Cmd Msg)
init  path filename query fragment page =
    ( Model
         LoadingMeta
         Nothing
         path
         filename
         query
         Nothing
         EmptyElement.view
         fragment
         page
         False
         
    , fetch GotMeta (path ++ metaFilename)
    )

type Msg
    = GotContent String
    | GotMeta String
    | FetchContent String
    | DoEmbed String
    | DoScroll (Html Msg)
    | NoOp String

update : Msg -> Model -> (Model, Cmd Msg)
update msg_ model =
    case msg_ of
        GotMeta str ->
            let
                meta = (parseMeta str)

                ( loadingState, fetchCmd ) =
                    case model.slug of
                        "" ->
                            ( Ready, Cmd.none )

                        slug ->
                            ( LoadingContent
                            , Task.perform FetchContent (Task.succeed slug) 
                            )
            in
            ( { model | state = loadingState, meta = meta
                                                        |> List.filter (\r -> case model.query of
                                                                                  ""
                                                                                    -> True
                                                                                  q
                                                                                    -> List.member q r.tags
                                                                            
                                                                        )
                                                        |> Just
              , raw = Nothing
              }
            , fetchCmd
            )

        GotContent str ->
            ( { model | raw = Just str, state = PrepareContent }
            , Task.perform DoEmbed (Task.succeed str)
            )

        DoEmbed str ->
            let
                dom = (Html.node "raw-html"
                                [ Html.Attributes.property "content" (Encode.string str) ]
                                []
                      )
            in
                ( model
                , Task.perform DoScroll (Task.succeed dom)
                )

        FetchContent slug ->
            ( { model | state = LoadingContent, slug = slug }
            , if slug == "" || model.slug == slug  && model.raw /= Nothing then
                Task.perform GotContent (Task.succeed <| Maybe.withDefault "" model.raw)
              else
                  let
                      contentMeta = selectMeta slug (Maybe.withDefault [] model.meta)
                      paginate = (Maybe.map (\r -> Maybe.withDefault False r.paginate) contentMeta)
                                    |> Maybe.withDefault False
                      suffix = if paginate then "" else ".html"
                  in
                        fetch GotContent (model.source ++ slug ++ suffix)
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


selectMeta : String -> List Meta -> Maybe Meta
selectMeta key metas
    = metas
      |> List.filter (\x -> x.slug == key)
      |> List.head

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
        (field "status" string)
        (field "slug" string)
        (maybe (field "paginate" bool))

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
