module Content exposing (..)

import Http
import Html exposing (Html, text, div)
import Html.Attributes
import Html.Parser as HtmlParser
import Yaml.Decode exposing (Decoder, list, field, map7, string, fromString)
import Json.Encode as Encode 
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
    
type LoadingState  = LoadingContent | LoadingMeta | PrepareContent | Ready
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
    | DoEmbed String
    | DoScroll (Html Msg)
    | NoOp String

update : Msg -> Model -> (Model, Cmd Msg)
update msg_ model =
    case msg_ of
        GotMeta str ->
            let
                meta = Just (parseMeta str)

                ( loadingState, fetchCmd ) =
                    case model.slug of
                        "" ->
                            ( Ready, Cmd.none )

                        slug ->
                            ( LoadingContent
                            , fetch GotContent (model.source ++ slug ++ ".html")
                            )
            in
            ( { model | state = loadingState, meta = meta, raw = Nothing }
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
            ( { model | state = LoadingContent }
            , fetch GotContent (model.source ++ slug ++ ".html")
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
