module Pages.Home.Home exposing (..)
import Url exposing (..)
import Browser exposing (..)
import Browser.Navigation as Nav
import Html exposing ( h1
                     , div
                     , text
                     , Html
                     , p
                     , span
                     , iframe
                     )

import Html.Attributes exposing ( class
                                , src
                                )
import Json.Decode exposing (Decoder
                            , field
                            , decodeValue
                            , map4
                            , string
                            , list
                            , Value)

import Common exposing (..)
import Components.HtmlList as HtmlList
import Pages.Home.RecentItems as RecentItems
import Pages.Home.Common exposing (..)
import Html.Attributes exposing (default)
import Route

type alias Model = Pages.Home.Common.Model
type alias HomeMe =
    { title : String
    , subtitle : String
    , about : String
    , interests : List String
    } 

init : Value -> Nav.Key -> Model
init flags navKey =
    let
        homeMe = decodeHomeMe flags
        longtext = "Suscipit perspiciatis mollitia quis ipsum. Ullam est aliquid sed voluptates"
    in
        Model
             homeMe.title
             homeMe.subtitle
             homeMe.about
             homeMe.interests
             [longtext, longtext]

update : String -> Model -> (Model, Cmd Msg)
update msg model =
    case (msg, model) of
        (_, m) ->
            (m, Cmd.none)
    
view : Model -> Html Msg
view model =
    div [class "homepage"] [ div [ class "home_me section"] [ h1 [class "title"] [ span [ class "logo" ][text "𝔡"], text model.title ]
                                    , div [ class "subtitle" ] [ text model.subtitle ]
                                    ]
                           , div [ class "logo-container" ] [ ] 
                           , div [ class "about_me section" ] [ text model.about ] 
                           , div [ class "section" ] [ HtmlList.view False "default_ul_list_style" "" model.interests]
                           , div [ class "section home_recent" ] [ p [][text "Recent Items"]
                                                                , (RecentItems.view model)
                                                                ]
                            
                           ]

rootDecoder : Decoder HomeMe
rootDecoder =
    (field "home" homeDecoder)

homeDecoder : Decoder HomeMe 
homeDecoder =
    map4  HomeMe
        (field "title" string)
        (field "subtitle" string)
        (field "about" string)
        (field "interests" (list string))
        
decodeHomeMe : Value -> HomeMe
decodeHomeMe value =
    let
        res = decodeValue rootDecoder value 
        fallback = HomeMe "" "" "" [] 
    in
        case res of
            Ok homeMe -> homeMe
            Err _ -> fallback

