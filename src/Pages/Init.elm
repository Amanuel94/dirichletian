module Pages.Init exposing (..)

import Browser exposing (..)
import Browser.Navigation as Nav
import Browser.Dom as Dom
import Html exposing (Html, div, p, text, h1, a, img, ul, li, nav, br, hr)
import Html.Attributes exposing (class, href, id)
import Task
import Dict

import Asset
import Common
import Components.Card as Card
import Components.EmptyElement as EmptyElement
import Content
import Content exposing (Page(..))
import Pages.Detail as Detail exposing (..)
import Pages.Detail exposing (Msg(..))

type alias Model =
    { overviews : List Overview
    , detail : Maybe (Detail.Model)
    , contentModel : Content.Model
    }


type alias Msg = Detail.Msg
      
-- init 
init : String -> String -> String -> String -> Maybe Content.Model -> Content.Page -> ( Model, Cmd Msg )
init source slug query fragment maybeContentModel contentPage =
    let
        ( contentModel, contentCmd ) = Content.getOrCreate
                                            source slug query fragment
                                            contentPage maybeContentModel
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

-- view
view : Model -> Html Msg -> Html Msg -> String -> Html Msg
view model heading description root =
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
        div [ class (if model.detail /= Nothing then "pages-detail" else "pages-root") ] <|
            if model.contentModel.state /= Content.Ready then
                [ div [ class "infinite-spinner"] [ img [ Asset.src Asset.loading][]
                                                  , div [  ] [ text loadingMessage ]
                                                  ]
                ]
            else
                case model.detail of
                    Nothing
                        -> [ div [ ] [ h1 [ class "page-heading" ] [ heading ]
                                     , p [ class "pages-sub" ] [ description ]
                                     , div [ class "pages-overviews" ]
                                         (( if model.contentModel.query /= "" && model.contentModel.slug == "" then
                                                 p [ class "filter-info" ] [text ("Showing results tagged '" ++ model.contentModel.query ++ "'" )]
                                             else
                                                 EmptyElement.view ) ::
                                                        ( model.overviews
                                                                |> applyQuery model.contentModel.query
                                                                |> List.map (Card.view (root)
                                                                                 << overviewToCardModel)
                                                        )
                                         )
                                     ]
                            , div [ class "pages-right-sidebar" ] [ nav [ class "pages-nav" ] [ ul [ class "pages-nav-ul", id "pages-nav-ul"]
                                                                        ( List.map ( \x -> li [][ a [ href ("#" ++ x.slug) ] [ text (x.title) ] ]
                                                                                    ) (applyQuery model.contentModel.query model.overviews)
                                                                        )
                                                                  ]
                                      , div [ class "pages-tags" ]
                                            [ div [ ] [ text "Tags on this page"]
                                            , div [ class "pages-tags-list" ]
                                                    ( model.overviews
                                                        |> List.map (.tags)
                                                        |> List.foldl List.append []
                                                        |> List.foldl (\k d -> Dict.insert k (Dict.get k d
                                                                                                    |> Maybe.withDefault 0
                                                                                                    |> (+) 1
                                                                                                ) d) Dict.empty
                                                        |> Dict.toList
                                                        |> List.sortBy Tuple.first
                                                        |> List.map (\(k, v) -> a [ href ("?q=" ++ k)] [ text ( k ++ "(" ++ String.fromInt(v) ++ ")") ])
                                                    )
                                            ]
                                     ]
                            ]
                    Just detail
                        -> [Detail.view detail]

-- helpers

applyQuery : String -> List Overview -> List Overview
applyQuery query metas =
    metas
        |> List.filter ( \r -> case query of
                                    ""
                                      -> True
                                    q
                                      -> List.member q r.tags
                                                                               )

overviewToCardModel : Overview -> Card.Model
overviewToCardModel overview =
    { title = overview.title 
    , subtitle = overview.description
    , subtitle2 = Nothing
    , status = Maybe.map projectStageToString overview.stage

    , ref = Just overview.link 
    , tags = overview.tags
    , slug = overview.slug
    , date = overview.date
    }

projectStageToString : Stage -> String
projectStageToString stage =
    case stage of
        Early ->
            "Early Stage"
        Mature ->
            "Relatively Mature"

metaToOverview : Content.Meta -> Overview
metaToOverview meta =
     let
        projectStage = Maybe.map ( \arg ->  if String.toLower arg == "early" then
                                                Early
                                         else
                                                Mature
                                 ) meta.status
     in 
      { title = meta.title
      , description = meta.description 
      , stage = projectStage
      , link = meta.link
      , tags = meta.tags
      , slug = meta.slug
      , date = meta.date
      }
