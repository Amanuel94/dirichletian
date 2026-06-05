module Main exposing (main)

-- import Pages.Home as Home exposing (..)
import Browser exposing (..)
import Browser.Navigation as Nav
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
    , about: About
    , flags: Value
    , key : Nav.Key
    , page : Page
    }

init : Value -> Url -> Nav.Key -> (Model, Cmd Msg) 
init flags url navKey =
    let

        aboutInit = decodeAbout flags
        barInit = Sidebar.init (url.path)
        bodyInit = Body.init flags

        components = Components bodyInit barInit
        about = aboutInit

    in
    changeRouteTo (Route.fromUrl url) components about navKey flags 
    

changeRouteTo : Maybe Route -> Components -> About -> Nav.Key -> Value -> (Model, Cmd Msg)
changeRouteTo maybeRoute components about navKey flags =
    let
        partial = Model components about flags navKey

        homeModel = Home.init about navKey
        projectsInit = Projects.init flags 
        projectsModel = Tuple.first projectsInit
        projectsCmd = Tuple.second projectsInit
        model = case maybeRoute of
                    Nothing ->
                        partial NotFound
                    Just Route.Home ->
                        partial (Home homeModel)
                    Just (Route.Projects Nothing) ->
                        partial (Projects projectsModel)
                    Just (Route.Socials) ->
                        partial NotFound
                    Just _ ->
                        partial NotFound
        in
            ( model
            , Cmd.batch [ maybeRoute
                            |> Maybe.withDefault Route.Home
                            |> Route.routeToTask
                            |> Task.perform ChangedPage
                       , Cmd.map GotProjectsMsg projectsCmd
                       ]
            )
                 
        
type Msg
    = ChangedUrl Url
    | ClickedLink Browser.UrlRequest
    | ChangedPage String
    | GotSidebarMsg Sidebar.Msg
    | GotProjectsMsg Projects.Msg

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
            changeRouteTo (Route.fromUrl url) model.components model.about model.key model.flags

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
                Projects.update subMsg projectsModel
                    |> updateWith model Projects GotProjectsMsg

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
                        
-- subscriptions : Model -> Sub Msg
-- subscriptions model =
--     case model.page of
--         Projects projectModel
--             -> let
--                  contentModel = projectModel.contentModel
--                  wrapper = GotProjectsMsg << Projects.GotContentMsg
--                in
--                    case contentModel.state of
--                         Content.LoadingMeta
--                             -> Content.readResource (wrapper << Content.GotMeta)
--                         Content.LoadingContent
--                             -> Content.readResource (wrapper << Content.GotContent)
--                         _
--                             -> Sub.none
--         _
--             -> Sub.none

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
