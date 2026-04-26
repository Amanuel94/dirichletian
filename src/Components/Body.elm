module Components.Body exposing (view) 

import Html exposing (Html,div)
import Html.Attributes exposing (class)
import Common exposing (Msg, HtmlDoc)

view : (Html Msg) -> Html Msg
view comp =
    div[ class "container"] [ comp ]   
