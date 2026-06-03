module Content exposing (..)

import Http
import Html exposing (Html, text, div)
import Html.Parser as HtmlParser
import Html.Parser.Util exposing(toVirtualDom)
import Yaml.Decode exposing (Decoder, list, field, map6, string, fromString)


type alias Meta =
    { title: String
    , date: String
    , description: String 
    , link: String
    , tags: List String
    , status: String
    }
    
type alias Data =
    { meta : Maybe (List Meta)    -- list of meta data of the content
                                  -- in the current dir, i.e., project, blog etc.
    , showing : Maybe Int -- the index of the opened content, Nothing if
                          -- no content is opened
    , raw : Maybe String
    }

type Model
    = Loading Data
    | Response Data 

init : String -> (Model, Cmd Msg)
init url =
    (noContent Loading, fetch url)

type Msg
    = GotContent (Result Http.Error String)
    | GotMeta (Result Http.Error String)
    | ChangeShowing Int

update : Msg -> Model -> (Model, Cmd Msg)
update msg_ model =
  case msg_ of
        GotMeta res
            -> case res of
                    Ok str
                        -> let
                            data = Data (Just (parseMeta str)) Nothing Nothing
                        in
                            (Response data, Cmd.none)
                    Err _
                        -> fallback 
        GotContent res
            -> case res of
                    Ok str
                        -> case model of
                            (Response data)
                                -> ( Response { data | raw = Just str }, Cmd.none )
                            (Loading data)
                                -> ( Response { data | raw = Just str }, Cmd.none )
                    Err _
                        -> fallback
        ChangeShowing index
            -> case model of
                Response data
                    -> ( Response { data | showing = Just index }, Cmd.none)
                Loading data
                    -> ( Response { data | showing = Just index }, Cmd.none)
                

noContent : (Data -> Model) -> Model 
noContent t =
    t (Data Nothing Nothing Nothing )

fallback : (Model, Cmd Msg)
fallback = ( noContent Response
           , Cmd.none
            )

-- fetchs HTML/YAML content from specified url
fetch : String -> Cmd Msg
fetch url = 
    let
        typ = url
                |> String.split "."
                |> List.reverse
                |> List.head
                |> Maybe.withDefault "html"
        got = if typ == "html" then
                  GotContent
              else
                  GotMeta
    in 
        Http.get
            { url = url
            , expect = Http.expectString got    
            }

parseContent : String -> Html msg
parseContent content =
    let
       nodes =  HtmlParser.run content
    in
        case nodes of
            Ok res
                -> div [ ] (toVirtualDom res)
            Err _
                -> div [ ] [ text "Couldn't load content" ]

decodeMeta : Decoder Meta
decodeMeta =
    map6 Meta
        (field "title" string)
        (field "date" string)
        (field "description" string)
        (field "link" string)
        (field "tags" (list string))
        (field "resname" string)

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
    
