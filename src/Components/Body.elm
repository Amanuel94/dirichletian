module Components.Body exposing (view) 

import Html exposing (Html,div, text)
import Html.Attributes exposing (class)

import Common exposing (Msg, HtmlDoc)
import Components.Sidebar as Sidebar
import Components.Footer as Footer

view : (Html Msg) -> Html Msg
view content =
    div[ class "container"] [ Sidebar.view (text "sidebar")
                            , content
                            , Footer.view
                            ]
