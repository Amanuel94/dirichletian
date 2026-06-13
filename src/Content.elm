module Content exposing (..)

import Http
import Html exposing (Html, text, div)
import Html.Parser as HtmlParser
import Yaml.Decode exposing (Decoder, list, field, map7, string, fromString)
import Task
import Process
import Browser.Dom as Dom

import Components.EmptyElement as EmptyElement


type alias Meta =
    { title: String
    , date: String
    , description: String 
    , link: String
    , tags: List String
    , status: String
    , slug : String
    }
    
type LoadingState  = LoadingContent | LoadingMeta | ParsingContent | Ready
type alias Model =
    { state : LoadingState
    , meta : Maybe (List Meta)
    , source : String
    , slug : String
    , raw : Maybe String
    , dom : Html Msg
    , fragment : String
    }

metaFilename : String
metaFilename = "index_meta.yaml"

init : String -> String -> String -> (Model, Cmd Msg)
init  path filename fragment =
    ( Model
         LoadingMeta
         Nothing
         path
         filename
         Nothing
         EmptyElement.view
         fragment
         
    , fetch GotMeta (path ++ metaFilename))

type Msg
    = GotContent String
    | GotMeta String
    | FetchContent String
    | DoParse String
    | ParsedContent (Html Msg)
    | NoOp String

update : Msg -> Model -> (Model, Cmd Msg)
update msg_ model =
  case msg_ of
        GotMeta str
            -> let
                meta = Just (parseMeta str)

                (loadingState, fetchCmd) = case model.slug of
                                               "" ->
                                                   ( Ready
                                                   , Cmd.none
                                                   )
                                               s ->
                                                    ( LoadingContent
                                                    , fetch (GotContent) (model.source ++ model.slug ++ ".html")
                                                    )
                
               in
                    ( { model | state = loadingState, meta = meta, raw = Nothing}
                    , fetchCmd
                    )
        GotContent str
            -> ( { model |  raw = Just str, state = ParsingContent  }
               , (Process.sleep 50 |> Task.perform (\_ -> DoParse str))
               )
        DoParse str
            -> ( model, parseContent str )
        FetchContent slug
            -> ( { model | state = LoadingContent }
                , fetch GotContent (model.source ++ slug ++ ".html")
                )
        ParsedContent dom
               -> let
                    partialCmd = toHeadingViewport ( \a -> case a of
                                                                Ok _ -> NoOp "Ok"
                                                                Err (Dom.NotFound s) -> NoOp s
                                                   )
                    in
                        ( { model | state =  Ready, dom = dom}
                        , case model.fragment of
                              "" ->
                                  Cmd.none
                              f ->
                                  partialCmd f 
                        )

        _
            -> ( model, Cmd.none )


toHeadingViewport : (Result Dom.Error () -> msg) -> String -> Cmd msg
toHeadingViewport f fragment =
    -- change the browser viewport to the viewport of the heading
    -- with the id fragment using Browser.Dom
    Dom.getElement fragment
        |> Task.andThen (\el -> Dom.setViewport 0 el.element.y)
        |> Task.attempt f
            
-- fetchs HTML/YAML content from specified url
fetch : (String -> Msg) -> String -> Cmd Msg
fetch t url = 
    -- requestResource(url)
    Http.get
        { url = url
        , expect = Http.expectString (t << Result.withDefault "")    
        }

parseContent : String -> Cmd Msg
parseContent content =
    Process.sleep 0
        |> Task.map
            (\_ ->
                content
                    |> HtmlParser.run HtmlParser.allCharRefs
                    |> Result.withDefault [ HtmlParser.Element "div" [] [ HtmlParser.Text "Couldn't parse content" ] ]
                    |> HtmlParser.nodesToHtml
                    |> div []
            )
        |> Task.perform ParsedContent

decodeMeta : Decoder Meta
decodeMeta =
    map7 Meta
        (field "title" string)
        (field "date" string)
        (field "description" string)
        (field "resname" string)
        (field "tags" (list string))
        (field "status" string)
        (field "slug" string)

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
