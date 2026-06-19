module Pages.Projects.Init exposing (..)

import Json.Decode exposing (Decoder, Value, field,  string, decodeValue)
import Browser exposing (..)
import Browser.Navigation as Nav
import Browser.Dom as Dom
import Html exposing (Html, div, p, text, h1, a, img, ul, li, nav)
import Html.Attributes exposing (class, href, id)
import Task

import Asset
import Common
import Components.Card as Card
import Components.EmptyElement as EmptyElement
import Content
import Content exposing (Page(..))
import Pages.Projects.Detail as Detail exposing (..)
import Pages.Projects.Detail exposing (Msg(..))

type alias Model =
    { overviews : List ProjectOverview
    , detail : Maybe (Detail.Model)
    , contentModel : Content.Model
    }

type alias Msg = Detail.Msg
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
      
-- init 
init : Value -> String -> String -> String -> Maybe Content.Model -> ( Model, Cmd Msg )
init flags slug query fragment maybeContentModel =
    let
        source = decodeSource flags
        ( contentModel, contentCmd ) = Content.getOrCreate
                                            source slug query fragment
                                            Content.Projects maybeContentModel
        model = Model
                    (List.map metaToOverview contentModel.metas)
                    Nothing
                    contentModel
    in
       ( model , Cmd.map GotContentMsg contentCmd)


-- update
update : Msg -> Model -> (Model, Cmd Msg) 
update msg model =
    case msg of
        GotContentMsg contentMsg
            -> let
                  ( contentModel, contentCmd ) = Content.update contentMsg model.contentModel        
                  ( indices, content ) = ( contentModel.metas, contentModel.dom )
                  key = if model.contentModel.query /= "" then
                            model.contentModel.slug ++ "/index"
                        else
                            model.contentModel.slug
                  contentIndex = Content.selectMeta key model.contentModel.metas
                  detail = Maybe.map metaToOverview contentIndex
                            |> Maybe.map (\overview -> { meta = overview
                                                       , content = Html.map GotContentMsg content
                                                       , toc = contentModel.toc
                                                                    |> Maybe.map ( Html.map GotContentMsg)
                                                       })
                in
                    ( { model
                      | contentModel = contentModel
                      , overviews =  indices
                                        |> List.map metaToOverview
                                        |> List.sortBy (.date) 
                                        |> List.reverse
                      , detail = detail
                      }
                    , Cmd.map GotContentMsg contentCmd
                    )
        RepositionNav
            -> if model.detail /= Nothing then
                   ( model, Cmd.none )
               else
                   ( model
                   , Dom.getViewportOf "projects-nav-ul"
                       |> Task.andThen (\vp -> Dom.setViewportOf "projects-nav-ul" 0 0)
                       |> Task.attempt (\_ -> NoOp "Reposition Done")
                   )
        _
            -> ( model, Cmd.none )

-- view
view : Model -> Html Msg
view model =
    let
        loadingMessage = case model.contentModel.state of
                             Content.LoadingMeta
                                 -> "Fetching front-matter..."
                             Content.LoadingContent
                                 -> "Fetching content..."
                             Content.PrepareContent
                                 -> "Preparing content"
                             _
                                 -> ""
    in
        div [ class (if model.detail /= Nothing then " projects-detail" else "projects-root") ] <|
            if model.contentModel.state /= Content.Ready then
                [ div [ class "infinite-spinner"] [ img [ Asset.src Asset.loading, class "infinite-spinner"][]
                                                  , div [  ] [ text loadingMessage ]
                                                  ]
                ]
            else
                case model.detail of
                    Nothing
                        -> [ div [ ] [ h1 [ class "project-heading" ] [ pageHeading ]
                                     , p [ class "projects-sub" ] [ pageDescription ]
                                     , div [ class "projects-overviews" ]
                                         ( ( if model.contentModel.query /= "" && model.contentModel.slug == "" then
                                                 p [ class "filter-info" ] [text ("Showing results tagged '" ++ model.contentModel.query ++ "'" )]
                                             else
                                                 EmptyElement.view ) ::
                                                        ( model.overviews
                                                                |> applyQuery model.contentModel.query
                                                                |> List.map (Card.view ("/projects/")
                                                                                 << overviewToCardModel)
                                                        )
                                         )
                                     ]
                            , nav [ class "projects-nav" ] [ ul [ class "projects-nav-ul", id "projects-nav-ul"]
                                                           ( List.map ( \x -> li [][ a [ href ("#" ++ x.slug) ] [ text (x.title) ] ]
                                                                    ) (applyQuery model.contentModel.query model.overviews)
                                                           )
                                      ]
                            ]
                    Just detail
                        -> [Detail.view detail]

-- helpers

applyQuery : String -> List ProjectOverview -> List ProjectOverview
applyQuery query metas =
    metas
        |> List.filter ( \r -> case query of
                                    ""
                                      -> True
                                    q
                                      -> List.member q r.tags
                                                                               )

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

overviewToCardModel : ProjectOverview -> Card.Model
overviewToCardModel overview =
    { title = overview.title 
    , subtitle = overview.description
    , subtitle2 = Nothing
    , status = Just (projectStageToString overview.stage)

    , ref = Just overview.link 
    , tags = overview.tags
    , slug = overview.slug
    , date = overview.date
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
      , date = meta.date
      }
