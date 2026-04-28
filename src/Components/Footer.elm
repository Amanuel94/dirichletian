module Components.Footer exposing (view)

import Html exposing (Html, div, text)
import Html.Attributes exposing (class)

import Common exposing (Msg) 
import Components.HtmlList as HtmlList 


view : Html Msg
view =
    div [ class "footer" ][ text "Copyright"
                          , HtmlList.view False "footer-socials" "" [ "email"
                                                                    , "github"
                                                                    , "telegram"
                                                                    , "linkedin"
                                                                    ]
                          ]
