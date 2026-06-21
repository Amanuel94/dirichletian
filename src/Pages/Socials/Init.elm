module Pages.Socials.Init exposing (init, view)
import Json.Decode exposing (Value, Decoder, field, string, map, map4, decodeValue, maybe, dict)
import Html exposing (Html, div, i, ul, li, a, text, form, label, button, input, textarea)
import Html.Attributes exposing (class, href, name, action, method, type_, rows, placeholder)
import Dict exposing (Dict)

init : Value -> Dict String String
init flags =
    decodeSocials flags

view : Dict String String -> Html msg
view model =
    div [ class "socials-container" ]
        [ div [ class "socials-desc" ] [ text "Here is a list of places where you can find me or my work at:" ]
        , ul [ class "socials-list"]
             ( Dict.map (\k v -> ( li [ class "socials-item" ]
                                     [ a [ href v ] [ text ( " " ++ k ) ]
                                     ]
                               )
                        ) model
                |> Dict.values
            )
        , div [ class "contact-me" ][ text "Alternatively, send me an email with the form below" ]
        , form [ class "contact-form", action "https://formspree.io/f/xojoanby", method "POST" ]
            [ div [ class "contact-form-section"][ input[ type_ "email", name "email", placeholder "Your email"][]]
            , div [ class "contact-form-section"][ textarea[ name "message", rows 10, placeholder "Your message"][ ] ]
            , button [ type_ "submit" ][ text "Send" ]
            ]
        ]
-- internals

decodeSocialsField : Decoder (Dict String String)
decodeSocialsField =
    (field "socials" (dict string))


decodeSocials : Value -> Dict String String
decodeSocials value =
    let
        decoded = decodeValue decodeSocialsField value
    in
        case decoded of
            Ok result -> result
            Err _ -> Dict.empty

getSocialFaIcon : String -> Html msg
getSocialFaIcon social =
    case social of
        "email" -> i [ class "fa-solid fa-envelope socials-icon" ] []
        "telegram" -> i [ class "fa-brands fa-telegram socials-icon" ] []
        "github" -> i [ class "fa-brands fa-github socials-icon" ] []
        "linkedin" -> i [ class "fa-brands fa-linkedin socials-icon" ] []
        _ -> i [ class "fa-link" ] []
