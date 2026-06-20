module Pages.Notes.Init exposing (..)

import Json.Decode exposing (Decoder, Value, field,  string, decodeValue)
import Html exposing (Html, text, div, a)
import Html.Attributes exposing (href)

import Content
import Pages.Notes.Detail as Detail exposing (..)
import Pages.Detail exposing (Msg(..))
import Pages.Init as BaseInit exposing (..)

type alias Model = BaseInit.Model
type alias Msg = Detail.Msg

notesHeading : Html Msg
notesHeading = text "Notes"

notesDescription : Html Msg
notesDescription = div [ ]
                  [ text "My personal collection of notes from texts on technical topics" ]
      
-- init 
init : Value -> String -> String -> String -> Maybe Content.Model -> ( Model, Cmd Msg )
init flags slug query fragment maybeContentModel =
    let
        source = decodeSource flags
        ( model, cmd ) = BaseInit.init source slug query fragment maybeContentModel Content.Notes
    in
        ( model, cmd )


-- update
update : Msg -> Model -> (Model, Cmd Msg) 
update msg model =
    BaseInit.update msg model

-- view
view : Model -> Html Msg
view model =
    BaseInit.view model notesHeading notesDescription "/notes/"

sourceDecoder : Decoder String
sourceDecoder =
    (field "notes-source" string)
            
decodeSource : Value -> String
decodeSource flags =
    let resultSource = decodeValue sourceDecoder flags
    in
        case resultSource of
            Ok src ->
                src
            Err _
                -> ""
