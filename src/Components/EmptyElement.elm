module Components.EmptyElement exposing (view)


import Html exposing (Html, div)
import Html.Attributes exposing (style)

import Common exposing (..)


view : Html Msg
view =
    div [ style "display" "none" ] []
