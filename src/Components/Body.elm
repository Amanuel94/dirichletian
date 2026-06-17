module Components.Body exposing (init, Model, view) 

import Html exposing (Html,div, text, img, p)
import Html.Attributes exposing (class)

import Components.SocialsList as SocialsList
import Asset
import Json.Decode exposing (Value, Decoder, field, string, map, map4, decodeValue, maybe)

type alias Model = { socials : SocialsList.Model }

-- init

init : Value -> Model
init flags =
    { socials = decodeSocials flags }



-- views

view : Model -> (Html msg) -> Html msg
view model content =
    div[ class "container"] [ div [ class "main" ] [ content]
                            , div [ class "footer" ][ p[][ text "Copyright 2026 © Amanuel Tewodros Getachew. All rights reserved." ]
                                                    , SocialsList.view model.socials  [ "email"
                                                                                      , "github"
                                                                                      , "telegram"
                                                                                      , "linkedin"
                                                                                      ]
                                                    ]

                            ]

-- internals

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
