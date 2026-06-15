module Pages.Projects.Root exposing (..)

import Json.Decode exposing (Decoder, Value, field,  string, decodeValue)
import Browser exposing (..)
import Browser.Navigation as Nav
import Html exposing (Html, div, p, text, h1, a, img)
import Html.Attributes exposing (class, href)

import Asset
import Common
import Components.Card as Card
import Components.EmptyElement as EmptyElement
import Content
import Content exposing (Page(..))
import Pages.Projects.Detail as Detail exposing (..)

type alias Model =
    { source : String -- where articles are fetched from  
    , overviews : List ProjectOverview
    , detail : Maybe (Detail.Model Msg)
    , detailView : Bool
    , contentModel : Content.Model
    }

type Msg
    = GotContentMsg Content.Msg
    | NoOp String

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
init : Value -> String -> String -> String -> Maybe Content.Model -> ( Model, Cmd Msg )
init flags slug query fragment maybeContentModel =
    let
        source = decodeSource flags
        (a, b) = Content.init source slug query fragment Content.Projects
        ( contentModel, contentCmd ) = case maybeContentModel of
                                            Nothing
                                                -> (a, b)
                                            Just cmodel
                                                -> case cmodel.page of
                                                        Content.Projects
                                                            -> Content.update ( Content.FetchContent slug ) { cmodel
                                                                                                            | fragment = fragment
                                                                                                            , query = query
                                                                                                            , meta = case query of
                                                                                                                         ""
                                                                                                                             -> cmodel.meta
                                                                                                                         q ->
                                                                                                                            cmodel.meta
                                                                                                                                |> Maybe.map (List.filter ((List.member q) << (.tags)))
                                                                                                            }
                                                        _
                                                            -> ( a, b )

                                        
        partial = Model
                    source
                    []
                    Nothing
                    False 
    in
       ( partial contentModel , Cmd.map GotContentMsg contentCmd)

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
                  ( contentModel, contentCmd ) = Content.update contentMsg model.contentModel        
                  ( meta, maybeContent ) = case contentModel.state of
                              Content.Ready
                                 -> ( Maybe.withDefault [] contentModel.meta
                                    , Just contentModel.dom
                                    )
                              _
                                 -> ( Maybe.withDefault [] contentModel.meta, Nothing )
                  overviews = List.map metaToOverview meta
                  maybeOverview = selectOverview model.contentModel.slug  overviews
                  ( detail, detailView ) = case ( maybeOverview, maybeContent) of
                                               ( Just overview, Just content )
                                                   -> ( Just { meta = overview, content = Html.map GotContentMsg content }
                                                      , True
                                                      )
                                                
                                               ( _, _ )
                                                   -> ( Nothing, False ) 
                in
                    ( { model
                      | contentModel = contentModel
                      , overviews = overviews
                      , detail = detail
                      , detailView = detailView 
                      }
                    , Cmd.map GotContentMsg contentCmd
                    )
        _
            -> ( model, Cmd.none )


selectOverview : String -> List ProjectOverview -> Maybe ProjectOverview
selectOverview key metas
    = metas
      |> List.filter (\x -> x.slug == key)
      |> List.head
                           
            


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
        div [ class "projects-root" ] <|
            if model.contentModel.state /= Content.Ready then
                [ div [ class "infinite-spinner"] [ img [ Asset.src Asset.loading, class "infinite-spinner"][]
                                                  , div [  ] [ text loadingMessage ]
                                                  ]
                ]
            else if model.detailView == False then
                [ h1 [ class "project-heading" ] [ pageHeading ]
                , p [ class "projects-sub" ] [ pageDescription ] 
                , div [ class "projects-overviews" ]
                    ( ( if model.contentModel.query /= "" then p [ class "filter-info" ] [text ("Showing results tagged '" ++ model.contentModel.query ++ "'" )] else EmptyElement.view ) ::
                        ( model.overviews
                                |> List.map (Card.view ("/projects/")
                                                << overviewToCardModel)
                        )
                    )
                ]
            else
                [ model.detail
                    |> Maybe.map Detail.view
                    |> Maybe.withDefault EmptyElement.view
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
      , date = meta.date
      , paginate = Maybe.withDefault False meta.paginate
      }
