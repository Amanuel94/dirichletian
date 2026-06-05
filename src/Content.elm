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
    
type alias Data =
    { meta : Maybe (List Meta)    -- list of meta data of the content
                                  -- in the current dir, i.e., project, blog etc.
    , showing : Maybe Int -- the index of the opened content, Nothing if
                          -- no content is opened
    , raw : Maybe String
    }

type LoadingState  = LoadingContent | LoadingMeta | Ready
type alias Model =
    { state : LoadingState
    , data : Data
    }

init : String -> (Model, Cmd Msg)
init url =
    (noContent LoadingMeta, fetch GotMeta url)

type Msg
    = GotContent String
    | GotMeta String
    | ChangeShowing Int
    | FetchContent String

update : Msg -> Model -> (Model, Cmd Msg)
update msg_ model =
  case msg_ of
        GotMeta str
            -> let
                    data = Data (Just (parseMeta str)) Nothing Nothing
               in
                    ( { state = Ready, data = data }, Cmd.none)
        GotContent str
            -> let data = model.data in
               ( { model | state = Ready
                 , data = { data | raw = Just str }
                 }
               , Cmd.none
               )
        ChangeShowing index
            -> let data = model.data in
               ( { model | state = Ready
                 , data = { data | showing = Just index }
                 }
               , Cmd.none
               )
        FetchContent slug
            -> let
                data = model.data
               in
                ( { state = LoadingContent, data = data }
                , fetch GotContent <| ("/content/projects/" ++ slug ++ ".html")
                )
                

noContent : LoadingState -> Model 
noContent t =
    Model t (Data Nothing Nothing Nothing )

-- fetchs HTML/YAML content from specified url
fetch : (String -> Msg) -> String -> Cmd Msg
fetch t url = 
    -- requestResource(url)
    Http.get
        { url = url
        , expect = Http.expectString (t << Result.withDefault "<div>hello</div>")    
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
