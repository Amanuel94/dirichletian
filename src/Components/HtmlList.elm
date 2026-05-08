module Components.HtmlList exposing (..)

import Html exposing (Html, ol,  ul, li, text, div)
import Html.Attributes exposing (class)
-- import Common exposing (Msg)

type alias Ordered = Bool

view : Ordered  -> String -> String -> List String -> Html msg
view ordered className def items =
    div [][(if ordered then ol else ul)  [ class className] ( items
                                                        |> List.map (List.singleton << text)
                                                        |> List.map (li [])  
                                                      )
          ]
 
