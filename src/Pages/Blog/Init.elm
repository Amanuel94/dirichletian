module Pages.Blog.Init exposing (..)

import Json.Decode exposing (Decoder, Value, field,  string, decodeValue)
import Html exposing (Html, text, div, a)
import Html.Attributes exposing (href)

import Content
import Pages.Blog.Detail as Detail exposing (..)
import Pages.Detail exposing (Msg(..))
import Pages.Init as Init exposing (..)

type alias Model = Init.Model
type alias Msg = Detail.Msg

blogHeading : Html Msg
blogHeading = text "Write-ups"

blogDescription : Html Msg
blogDescription = div [ ]
                  [ text "My find-outs and opinions on stuff"]
      
-- init 
init : Value -> String -> String -> String -> Maybe Content.Model -> ( Model, Cmd Msg )
init flags slug query fragment maybeContentModel =
    let
        source = decodeSource flags
        ( model, cmd ) = Init.init source slug query fragment maybeContentModel Content.Blog
    in
       ( model, cmd )


-- update
update : Msg -> Model -> (Model, Cmd Msg) 
update msg model =
    Init.update msg model

-- view
view : Model -> Html Msg
view model =
    Init.view model blogHeading blogDescription "/blog/"

sourceDecoder : Decoder String
sourceDecoder =
    (field "blog-source" string)
            
decodeSource : Value -> String
decodeSource flags =
    let resultSource = decodeValue sourceDecoder flags
    in
        case resultSource of
            Ok src ->
                src
            Err _
                -> ""
