module Pages.Projects.Init exposing (..)

import Json.Decode exposing (Decoder, Value, field,  string, decodeValue)
import Html exposing (Html, text, div, a)
import Html.Attributes exposing (href)

import Content
import Pages.Projects.Detail as Detail exposing (..)
import Pages.Detail exposing (Msg(..))
import Pages.Init as Init exposing (..)

type alias Model = Init.Model
type alias Msg = Detail.Msg

projectsHeading : Html Msg
projectsHeading = text "Completed and Ongoing Projects"

projectsDescription : Html Msg
projectsDescription = div [ ]
                  [ text "Below is a list of projects that I have done / am doing at the moment. "
                  , text "Click on one to see the details. "
                  , text "Please refer to the "
                  , a [ href "/socials" ] [ text "the contacts page" ]
                  , text " if you want to contribute"
                  ]
      
-- init 
init : Value -> String -> String -> String -> Maybe Content.Model -> ( Model, Cmd Msg )
init flags slug query fragment maybeContentModel =
    let
        source = decodeSource flags
        ( model, cmd ) = Init.init source slug query fragment maybeContentModel Content.Projects
    in
       ( model, cmd )


-- update
update : Msg -> Model -> (Model, Cmd Msg) 
update msg model =
    Init.update msg model

-- view
view : Model -> Html Msg
view model =
    Init.view model projectsHeading projectsDescription "/projects/"

sourceDecoder : Decoder String
sourceDecoder =
    (field "projects-source" string)
            
decodeSource : Value -> String
decodeSource flags =
    let resultSource = decodeValue sourceDecoder flags
    in
        case resultSource of
            Ok src ->
                src
            Err _
                -> ""
