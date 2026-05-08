module Components.EmptyElement exposing (view)


import Html exposing (Html, div)
import Html.Attributes exposing (style)

import Common exposing (..)


view : Html msg
view =
    div [ style "display" "none" ] []
