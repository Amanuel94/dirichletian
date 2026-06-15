module Main exposing (main)

-- import Pages.Home as Home exposing (..)
import Browser exposing (..)
import Browser.Navigation as Nav
import Browser.Dom as Dom
import Url exposing (Url)
import Html exposing (..)
import Json.Decode exposing (Value)
import Task

import Common exposing (About)
import Components.Body as Body 
import Components.Sidebar as Sidebar exposing (..)
import Pages.Home.Home as Home exposing (decodeAbout)
import Pages.Projects.Root as Projects
import Pages.NotFound as NotFound
import Route exposing (Route)
import Content

type alias Components  =
    { body : Body.Model
    , bar : Sidebar.Model -- because it is to be extended
    }

type Page
    = NotFound
    | Home Home.Model
    | Projects Projects.Model

type alias Model =
    { components : Components
    , flags: Value
    , key : Nav.Key
    , contentModel : Maybe Content.Model
    , page : Page
    }

init : Value -> Url -> Nav.Key -> (Model, Cmd Msg) 
init flags url navKey =
    let

        barInit = Sidebar.init (url.path)
        bodyInit = Body.init flags
        components = Components bodyInit barInit
        contentModel = Nothing

    in
    changeRouteTo (Route.fromUrl url) components navKey flags (Maybe.withDefault "" url.fragment) contentModel 
    

changeRouteTo : Maybe Route -> Components -> Nav.Key -> Value -> String -> Maybe Content.Model -> (Model, Cmd Msg)
changeRouteTo maybeRoute components navKey flags fragment maybeContentModel =
    let
        partial = Model components flags navKey
        cmd = maybeRoute
                |> Maybe.withDefault Route.Home
                |> Route.routeToTask
                |> Task.perform ChangedPage
        internalLink = maybeRoute
                |> Maybe.withDefault Route.Home
                |> Route.root
        in
            case maybeRoute of
                Nothing
                    -> ( partial Nothing NotFound, cmd )
                Just Route.Home
                    -> ( partial Nothing (Home (Home.init flags)), Cmd.none )
                Just (Route.Projects maybeSlug maybeQuery)
                    -> let
                        slug = Maybe.withDefault "" maybeSlug
                        query = Maybe.withDefault "" maybeQuery

                       in
                           case Projects.init flags slug query fragment maybeContentModel of
                                ( subModel, subCmd )
                                    -> (  partial maybeContentModel (Projects subModel)
                                        ,  Cmd.batch [ Cmd.map GotProjectsMsg subCmd
                                                     , cmd
                                                     ]
                                       )
                _
                    -> (partial Nothing NotFound, cmd)


type Msg
    = ChangedUrl Url
    | ClickedLink Browser.UrlRequest
    | ChangedPage String
    | GotSidebarMsg Sidebar.Msg
    | GotProjectsMsg Projects.Msg
    | NoOp String

update : Msg -> Model -> (Model, Cmd Msg)
update msg model = 
    case ( msg, model.page ) of
        ( ClickedLink urlRequest, _ ) ->
            case urlRequest of
                Internal url ->
                    ( model
                    , Nav.pushUrl model.key (Url.toString url)
                    )

                External url ->
                    ( model
                    , Nav.load url
                    )
        ( ChangedUrl url, _ ) ->
            changeRouteTo (Route.fromUrl url) model.components model.key model.flags (Maybe.withDefault ""  url.fragment) model.contentModel

        ( ChangedPage internalLink, _ ) ->
            let

                components = model.components
                barUpdate = Sidebar.update
                            (Sidebar.ChangeActiveLink internalLink) 
                            components.bar
            in
            case barUpdate of
                (bar, cmd) ->
                    ( { model | components = { components | bar = bar } }
                    , Cmd.map GotSidebarMsg cmd 
                    )

        ( GotSidebarMsg subMsg, _ ) ->
            let
                components = model.components
                barUpdate = Sidebar.update subMsg (components.bar)
            in
                case barUpdate of
                    (bar, cmd) ->
                        ( { model | components = { components | bar = bar } }
                        , Cmd.map GotSidebarMsg cmd 
                        )

        ( GotProjectsMsg subMsg, Projects projectsModel ) ->
            let
                ( model_, cmd) = Projects.update subMsg projectsModel
                                    |> updateWith model Projects GotProjectsMsg
                updatedContentModel = case model_.page of
                                           Projects updatedProjectsModel
                                               -> updatedProjectsModel.contentModel
                                           _
                                               -> projectsModel.contentModel
            in
                ( { model_ | contentModel = Just updatedContentModel  }
                , cmd
                )

        ( _, _ ) ->
            (model, Cmd.none) 
                
-- used to convert (subModel, Cmd subMsg) to (Model, Cmd Msg)
updateWith : Model -> (subModel -> Page) -> (subMsg -> Msg) -> (subModel, Cmd subMsg) -> (Model, Cmd Msg) 
updateWith model toModel gotMsg subUpdate =
    case subUpdate of
        ( subModel, subCmd )
            -> ( { model | page = toModel subModel }
               , Cmd.map gotMsg subCmd
               )
    
                        
subscriptions : Model -> Sub Msg
subscriptions model =
    Sub.none
                        
view : Model -> Document Msg
view model =
    { title = "dirichletian"
    , body = [ Sidebar.view model.components.bar
                   |> Html.map GotSidebarMsg
             , Body.view model.components.body (getPageView model) 
             ]
    }

getPageView : Model -> Html Msg
getPageView model =
    case model.page of
        Home homeModel
            -> Home.view homeModel
        Projects projectsModel
            -> Projects.view projectsModel
                 |> Html.map GotProjectsMsg
        NotFound
            -> NotFound.view     
-- 

main : Program Value Model Msg
main =
    Browser.application 
        { init = init
        , update = update
        , onUrlRequest = ClickedLink
        , onUrlChange = ChangedUrl
        , subscriptions = subscriptions
        , view = view
        }
