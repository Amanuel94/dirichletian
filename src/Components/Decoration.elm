module Components.Decoration exposing (..)

import Html exposing (Html, div, img)
import Html.Attributes exposing (class, width)
import Json.Decode exposing (string, Value, field)
import Json.Decode exposing (decodeValue)

import Common exposing (Msg)
import Asset

view : String -> Html Msg
view filename =
    div [ class "decoration" ][ img [ filename
                                             |> Asset.decoration
                                             |> Asset.src
                                    , width 200
                                    ][]
                              ]


decodeDecoration : Value -> String
decodeDecoration value =
   let
       result = decodeValue (field "decorations" string) value
    in
        case result of
            Ok str -> str
            Err _ -> "banner-2.png"
