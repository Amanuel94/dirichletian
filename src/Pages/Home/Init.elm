module Pages.Home.Init exposing (..)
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
import Html.Attributes exposing (default)
import Route

-- model
type alias About =
    { title : String
    , subtitle : String
    , about : String
    , interests : List String
    } 

type alias Model =
    { about : About
    , recentItems : List String
    }

-- init
init : Value -> Model
init flags =
    let
        longtext = "Suscipit perspiciatis mollitia quis ipsum. Ullam est aliquid sed voluptates"
        about = decodeAbout flags  
    in
        Model
             about
             [longtext, longtext]

-- update
update : String -> Model -> (Model, Cmd msg)
update msg model =
    case (msg, model) of
        (_, m) ->
            (m, Cmd.none)
    

-- view
view : Model -> Html msg
view model =
    div [class "homepage"] [ div [ class "home_me section"] [ h1 [class "title"] [ span [ class "logo" ][text "𝔡"], text model.about.title ]
                                    , div [ class "subtitle" ] [ text model.about.subtitle ]
                                    ]
                           , div [ class "logo-container" ] [ ] 
                           , div [ class "about_me section" ] [ text model.about.about ] 
                           , div [ class "section" ] [ HtmlList.view False "default_ul_list_style" "" model.about.interests]
                           , div [ class "section home_recent" ] [ p [][text "Recent Items"]
                                                                 , (RecentItems.view model.recentItems)
                                                                 ]
                            
                           ]
rootDecoder : Decoder About
rootDecoder =
    (field "home" homeDecoder)

homeDecoder : Decoder About 
homeDecoder =
    map4  About
        (field "title" string)
        (field "subtitle" string)
        (field "about" string)
        (field "interests" (list string))
        
decodeAbout : Value -> About
decodeAbout value =
    let
        res = decodeValue rootDecoder value 
        fallback = About "" "" "" [] 
    in
        case res of
            Ok homeMe -> homeMe
            Err _ -> fallback

