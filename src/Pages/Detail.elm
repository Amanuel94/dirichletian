module Pages.Detail exposing (..)

import Html exposing (Html, h1, hr, div, text, a, p)
import Html.Attributes exposing (class, href)
import Utils.DateUtils exposing (formatYmd)
import Content
import Components.EmptyElement as EmptyElement

type Msg
    = GotContentMsg Content.Msg

type Stage = Early | Mature 
type alias Overview =
    { title : String
    , description : String
    , stage : Maybe Stage
    , link : String
    , tags : List String
    , date : String
    , slug : String
    }

type alias Model=
   { meta : Overview 
   , content : Html Msg 
   , toc : Maybe (Html Msg)
   } 


view : Model -> Html Msg
view model
    = let
        hasToc = if model.toc == Nothing then False else True
      in
          div [ class ("page-detail-super" ++ if hasToc then "" else " page-detail-super-without-toc") ]
                [ div [ class "page-detail-container" ]
                        [ div [ class "page-detail-meta" ]
                            [ h1 [] [ a [ href model.meta.link ] [ text model.meta.title ] ]
                            , div [ class "page-detail-date" ] [ text (formatYmd model.meta.date)]
                            , hr [][]
                            ]
                        ,  div [ class "page-detail-content" ] [ model.content ]
                        ]
                , case model.toc of
                        Nothing ->
                            EmptyElement.view
                        Just toc ->
                            div [ class "pages-detail-toc" ] [ p [ class "pages-detail-toc-label" ][ text "Table of Contents" ]
                                                                , toc
                                                                ]
                ]
