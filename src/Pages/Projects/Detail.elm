module Pages.Projects.Detail exposing (..)

import Html exposing (Html, h1, hr, div, text, a, li, ul)
import Html.Attributes exposing (class, href)
import Utils.DateUtils exposing (formatYmd)
import Content
import Components.EmptyElement as EmptyElement

type Msg
    = GotContentMsg Content.Msg
    | RepositionNav
    | NoOp String

type ProjectStage = Early | Mature 
type alias ProjectOverview =
    { title : String
    , description : String
    , stage : ProjectStage
    , link : String
    , tags : List String
    , date : String
    , slug : String
    }

type alias Model=
   { meta : ProjectOverview 
   , content : Html Msg 
   , toc : Maybe (Html Msg)
   } 


view : Model -> Html Msg
view model
    = let
        hasToc = if model.toc == Nothing then False else True
      in
          div [ class ("project-detail-super" ++ if hasToc then "" else " project-detail-super-without-toc") ]
                [ div [ class "project-detail-container" ]
                        [ div [ class "project-detail-meta" ]
                            [ h1 [] [ a [ href model.meta.link ] [ text model.meta.title ] ]
                            , div [ class "project-detail-date" ] [ text (formatYmd model.meta.date)]
                            , hr [][]
                            ]
                        ,  div [ class "project-detail-content" ] [ model.content ]
                        ]
                , case model.toc of
                        Nothing ->
                            EmptyElement.view
                        Just toc ->
                            div [ class "projects-detail-toc" ] [ toc ]
                ]
