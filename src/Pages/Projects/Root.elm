module Pages.Projects.Root exposing (..)

import Json.Decode exposing (Decoder, Value, field,  string, decodeValue)
import Browser exposing (..)
import Browser.Navigation as Nav
import Html exposing (Html, div, p, text, h1, a)
import Html.Attributes exposing (class, href)

import Common
import Components.Card as Card
import Content
-- to display a list of cards for
-- projects I want to link via link

-- MODEL

type ProjectStage = Early | Mature 
type alias ProjectOverview =
    { title : String
    , description : String
    , stage : ProjectStage
    , link : String
    , tags : List String
    , slug : String
    }

type alias Model =
    { source : String -- where articles are fetched from  
    , overviews : List ProjectOverview
    , contentModel : Content.Model
    }

type Msg
    = GotContentMsg Content.Msg

pageHeading : Html Msg
pageHeading = text "Completed and Ongoing Projects"

pageDescription : Html Msg
pageDescription = div [ ]
                  [ text "Below is a list of projects that I have done / am doing at the moment. "
                  , text "Click on one to see the details. "
                  , text "Please refer to the "
                  , a [ href "/socials" ] [ text "the contacts page" ]
                  , text " if you want to contribute"
                  ]
      
-- INIT 
init : Value -> ( Model, Cmd Msg )
init flags =
    let
        source = decodeSource flags
        contentInit = Content.init source
        contentModel = Tuple.first contentInit 
        contentCmd = Tuple.second contentInit
        model = Model source [] contentModel 
    in
        ( model, Cmd.map GotContentMsg contentCmd )

sourceDecoder : Decoder String
sourceDecoder =
    (field "projects-source" string)
            
decodeSource : Value -> String
decodeSource flags =
    let resultSource = decodeValue sourceDecoder flags
    in
        case resultSource of
            Ok src ->
                src
            Err _
                -> ""

update : Msg -> Model -> (Model, Cmd Msg) 
update msg model =
    case msg of
        GotContentMsg contentMsg
            -> let
                  contentUpdate = Content.update contentMsg model.contentModel        
                  contentModel = Tuple.first contentUpdate 
                  contentCmd = Tuple.second contentUpdate
                  metas = case contentModel.state of
                              Content.Ready
                                 -> Maybe.withDefault [] contentModel.data.meta
                              _
                                 -> []
                in
                    ( { model
                      | contentModel = contentModel
                      , overviews = metas
                           |> List.map metaToOverview
                      }
                    , Cmd.map GotContentMsg contentCmd
                    )


view : Model -> Html Msg
view model =
    div [ class "projects-root" ] [ h1 [ class "project-heading" ] [ pageHeading ]
                                  , p [ class "projects-sub" ] [ pageDescription ] 
                                  , div [ class "projects-overviews" ]
                                      ( model.overviews
                                              |> List.map (Card.view (GotContentMsg << Content.FetchContent )
                                                               << overviewToCardModel)
                                      )
                                  , Maybe.withDefault ( div [] [text "No Content"] )
                                      <| ( Maybe.map Content.parseContent (model.contentModel.data.raw) )
                                  ]


overviewToCardModel : ProjectOverview -> Card.Model
overviewToCardModel overview =
    { title = overview.title 
    , subtitle = overview.description
    , subtitle2 = Nothing
    , status = Just (projectStageToString overview.stage)

    , ref = Just overview.link 
    , tags = overview.tags
    , slug = overview.slug
    }

projectStageToString : ProjectStage -> String
projectStageToString stage =
    case stage of
        Early ->
            "Early Stage"
        Mature ->
            "Relatively Mature"

metaToOverview : Content.Meta -> ProjectOverview
metaToOverview meta =
     let
        projectStage = if String.toLower meta.status == "early" then
                           Early
                        else
                           Mature
     in 
      { title = meta.title
      , description = meta.description 
      , stage = projectStage
      , link = meta.link
      , tags = meta.tags
      , slug = meta.slug
      }
