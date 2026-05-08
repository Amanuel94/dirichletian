module Components.SocialsList exposing (..)

import Html exposing (Html, text, div, i, a, ul, li)
import Html.Attributes exposing (href, class)

-- import Common exposing (Msg)

type alias Model =
    { email : Maybe String
    , telegram : Maybe String
    , github : Maybe String
    , linkedin : Maybe String
    } 


view : Model -> List String -> Html msg 
view model socials =
    ul [ class "footer-socials"] ( socials 
                                    |> List.map (createLink model) 
                                    |> List.map (li [] << List.singleton)
                                 )


createLink : Model -> String -> Html msg
createLink model social =
    a [ href (getSocialsLink model social) ] [ getSocialFaIcon social ]

getSocialFaIcon : String -> Html msg
getSocialFaIcon social =
    case social of
        "email" -> i [ class "fa-solid fa-envelope socials-icon" ] []
        "telegram" -> i [ class "fa-brands fa-telegram socials-icon" ] []
        "github" -> i [ class "fa-brands fa-github socials-icon" ] []
        "linkedin" -> i [ class "fa-brands fa-linkedin socials-icon" ] []
        _ -> i [ class "fa-link" ] []

getSocialsLink : Model -> String -> String
getSocialsLink model social =
    case social of
        "email" -> Maybe.withDefault "" model.email 
        "telegram" -> Maybe.withDefault "" model.telegram 
        "github" -> Maybe.withDefault "" model.github 
        "linkedin" -> Maybe.withDefault "" model.linkedin 
        _ -> "" 
        
