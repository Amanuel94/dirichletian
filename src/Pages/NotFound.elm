module Pages.NotFound exposing (view)

import Html exposing (Html, div, h1, img, main_, text, i)
import Html.Attributes exposing (alt, class, id, src, tabindex)



-- VIEW

view : Html msg
view =
        main_ [ id "content", class "container", tabindex -1 ]
            [ h1 [ class "not-found-header" ] [ i [ class "fa fa-exclamation-triangle"] []
                                              ,  text " 404"
                                              ]
            , div [ class "not-found" ] [ text "ϑhe page you are looking for does not exist (any longer)." ]
            ]
