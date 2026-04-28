module Components.Footer exposing (Model, view, init)

import Html exposing (Html, div, text, p)
import Html.Attributes exposing (class)
import Json.Decode exposing (Value, Decoder, field, string, map, map4, decodeValue, maybe)

import Common exposing (Msg) 
import Components.SocialsList as SocialsList


type alias Model = { socials : SocialsList.Model }

init : Value -> (Model, Cmd Msg)
init flags =
    ({ socials = decodeSocials flags}, Cmd.none)



view : Model -> Html Msg
view model =
    div [ class "footer" ][ p [] [text "Copyright 2026 © Amanuel Tewodros Getachew. All rights reserved."]
                            , SocialsList.view model.socials  [ "email"
                                                              , "github"
                                                              , "telegram"
                                                              , "linkedin"
                                                              ]
                          ]

decodeSocialsField : Decoder Model
decodeSocialsField =
    map Model
    (field "socials" socialsDecoder)

socialsDecoder : Decoder SocialsList.Model
socialsDecoder =
    map4 SocialsList.Model
        (field "email" <| maybe string)
        (field "telegram" <| maybe string)
        (field "github"  <| maybe string)
        (field "linkedin" <| maybe string)

decodeSocials : Value -> SocialsList.Model 
decodeSocials value =
    let
        decoded = decodeValue decodeSocialsField value
    in
        case decoded of
            Ok result -> result.socials
            Err _ -> SocialsList.Model Nothing Nothing Nothing Nothing
