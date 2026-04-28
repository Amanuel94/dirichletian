module Pages.Home.Home exposing (..)
import Url exposing (..)
import Browser exposing (..)
import Html exposing ( h1
                     , div
                     , text
                     , Html
                     )

import Html.Attributes exposing (class)
import Common exposing (..)
import Components.HtmlList as HtmlList
import Pages.Home.RecentItems as RecentItems
import Pages.Home.HomeModel exposing (Model)


init : () -> Url -> Model -> (Model, Cmd Msg)
init () url model = ({recentItems = ["item 1", "item 2"]}, Cmd.none)

update : String -> Model -> (Model, Cmd Msg)
update msg model =
    case (msg, model) of
        (_, m) ->
            (m, Cmd.none)
    
view : Model -> Html Msg
view model =
    div [class "homepage"] [ div [ class "home_me section"] [ h1 [class "title"] [text "dirichletian"]
                                    , div [ class "subtitle" ] [ text "Amanuel Tewodros Getachew" ]
                                    ]
                           , div [class "about_me section"] [ text "Software Engineer with lots of interests." ] 
                           , div [class "section"] [ HtmlList.view False "default_ul_list_style" "" [ "Combinatorics"
                                                                                     , "Algorithms"
                                                                                     , "Algebra"
                                                                                     , "Functional Programming"
                                                                                     , "Emacs"
                                                                                     ]
                                                   ]
                            , div [class "section home_recent"] [ (RecentItems.view model)]
                            
                           ]
