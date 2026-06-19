module Pages.Projects.Detail exposing (..)

import Html exposing (Html, h1, hr, div, text, a)
import Html.Attributes exposing (class, href)
import Utils.DateUtils exposing (formatYmd)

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

type alias Model msg =
   { meta : ProjectOverview 
   , content : Html msg 
   } 


view : (Model msg) -> Html msg
view model
    = div [ class "project-detail-container" ]
      [ div [ class "project-detail-meta" ]
            [ h1 [] [ a [ href model.meta.link ] [ text model.meta.title ] ]
            , div [ class "project-detail-date" ] [ text (formatYmd model.meta.date)]
            , hr [][] 
            ]
     ,  div [ class "project-detail-content" ] [ model.content ]
     ]
