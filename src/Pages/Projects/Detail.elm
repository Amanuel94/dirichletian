module Pages.Projects.Detail exposing (..)

import Html exposing (Html)
import Pages.Detail as Detail exposing (..)

type alias Msg = Detail.Msg

type alias Model = Detail.Model

view : Model -> Html Msg
view model =
    Detail.view model
