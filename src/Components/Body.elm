module Components.Body exposing (init, Model, view) 

import Html exposing (Html,div, text)
import Html.Attributes exposing (class)

import Common exposing (Msg)
import Components.Footer as Footer

import Json.Decode exposing (Value)

type alias Model = { footerModel : Footer.Model }

init : Value -> (Model, Cmd Msg)
init flags =
    let
        footerInit = Footer.init flags
    in
    case footerInit of 
        (model, cmd) -> ({ footerModel = model }, cmd)


view : Model -> (Html Msg) -> Html Msg
view model content =
    div[ class "container"] [ div [ class "main" ] [ content ]
                            , Footer.view model.footerModel
                            ]
