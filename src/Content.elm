module Content exposing (..)

import Http
import Html exposing (Html, text, div)
import Html.Parser as HtmlParser
import Yaml.Decode exposing (Decoder, list, field, map7, string, fromString)


type alias Meta =
    { title: String
    , date: String
    , description: String 
    , link: String
    , tags: List String
    , status: String
    , slug : String
    }
    
type LoadingState  = LoadingContent | LoadingMeta | Ready
type alias Model =
    { state : LoadingState
    , meta : Maybe (List Meta)
    , source : String
    , slug : String
    , raw : Maybe String
    }

metaFilename : String
metaFilename = "index_meta.yaml"

init : String -> String -> (Model, Cmd Msg)
init path filename =
    ( Model
         LoadingMeta
         Nothing
         path
         filename
         Nothing
    , fetch GotMeta (path ++ metaFilename))

type Msg
    = GotContent String
    | GotMeta String
    | FetchContent String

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
            -> ( { model | state = Ready, raw = Just str }
               , Cmd.none
               )
        FetchContent slug
            -> ( { model | state = LoadingContent }
                , fetch GotContent (model.source ++ slug ++ ".html")
                )

-- fetchs HTML/YAML content from specified url
fetch : (String -> Msg) -> String -> Cmd Msg
fetch t url = 
    -- requestResource(url)
    Http.get
        { url = url
        , expect = Http.expectString (t << Result.withDefault "")    
        } 

parseContent : String -> Html msg
parseContent content =
    let
       res =  content
                    |> HtmlParser.run HtmlParser.allCharRefs
    in
        case res of
            Ok nodes
                -> div [ ] (HtmlParser.nodesToHtml nodes)
            Err err
                -> div [ ] [ text "Couldn't parse content" ]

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
    
subscriptions : Model -> Sub Msg
subscriptions _ =
    Sub.none

-- port requestResource : String -> Cmd msg
-- port readResource : (String -> msg) -> Sub msg
