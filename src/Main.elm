module Main exposing (main)

import Browser exposing (..)
import Browser.Navigation as Nav
import Browser.Dom as Dom
import Url exposing (Url)
import Html exposing (..)
import Json.Decode exposing (Value)
import Task
import Dict exposing (Dict)

import Components.Body as Body 
import Components.Sidebar as Sidebar exposing (..)
import Pages.Home.Init as Home
import Pages.Socials.Init as Socials
import Pages.Projects.Init as Projects
import Pages.Blog.Init as Blog
import Pages.Notes.Init as Notes
import Pages.Init as BasePage
import Pages.NotFound as NotFound
import Route exposing (Route)
import Content

-- model

-- visual components
type alias Components  =
    { body : Body.Model
    , bar : Sidebar.Model
    }

type Page
    = NotFound
    | Home Home.Model
    | Projects Projects.Model
    | Blog Blog.Model
    | Notes Notes.Model
    | Socials (Dict String String)

type alias Model =
    { components : Components
    , flags: Value
    , key : Nav.Key
    -- some pages dont require a dedicated content model thus thes contentModel
    -- is typed Maybe in the main application
    , contentModel : Maybe Content.Model
    , page : Page
    }

-- init
-- initializes the application with components and routes to the appropriate page
-- depending on browser url and fragments
init : Value -> Url -> Nav.Key -> (Model, Cmd Msg) 
init flags url navKey =
    let

        barInit = Sidebar.init (url.path)
        bodyInit = Body.init flags
        components = Components bodyInit barInit
        contentModel = Nothing

    in
        changeRouteTo
            (Route.fromUrl url)
            components
            navKey
            flags
            (Maybe.withDefault "" url.fragment)
            contentModel 
    

changeRouteTo : Maybe Route -> Components -> Nav.Key -> Value -> String -> Maybe Content.Model -> (Model, Cmd Msg)
changeRouteTo maybeRoute components navKey flags fragment maybeContentModel =
    let
        partial = Model components flags navKey
        -- ChangedPage serves as hook to perform actions when the use navigates throughout
        -- the application
        hook = maybeRoute
                |> Maybe.withDefault Route.Home
                |> Route.routeToTask
                |> Task.perform ChangedPage

        homeModel = Home.init flags
    in
        case maybeRoute of
            Nothing
                -> ( partial Nothing NotFound, hook )
            Just Route.Home
                -> ( partial Nothing (Home homeModel), Cmd.none )
            Just ( Route.ContentRoute page maybeSlug maybeQuery)
                -> let
                        slug = Maybe.withDefault "" maybeSlug
                        query = Maybe.withDefault "" maybeQuery
                        ( init_, pageName, msgName ) = initializer page
                        ( pageModel, pageCmd ) = init_ flags
                                                       slug query fragment
                                                       maybeContentModel

                   in
                    ( partial maybeContentModel (pageName pageModel)
                    , Cmd.batch [ Cmd.map msgName pageCmd
                                , hook
                                ]
                    )
            Just Route.Socials
                -> (partial Nothing (Socials (Socials.init flags)), hook)

type alias InitType msg = (Value -> String -> String -> String -> (Maybe Content.Model) -> ( BasePage.Model, Cmd msg)) 

initializer : Route.ContentPage ->  (InitType BasePage.Msg, (BasePage.Model -> Page), (BasePage.Msg -> Msg))
initializer page =
    case page of
        Route.Projects ->
            ( Projects.init, Projects, GotProjectsMsg)
        Route.Blog ->
            ( Blog.init, Blog, GotBlogMsg)
        Route.Notes ->
            ( Notes.init, Notes, GotNotesMsg)

type Msg
    = ChangedUrl Url
    | ClickedLink Browser.UrlRequest
    | ChangedPage String
    | GotSidebarMsg Sidebar.Msg
    | GotProjectsMsg Projects.Msg
    | GotBlogMsg Blog.Msg
    | GotNotesMsg Notes.Msg
    | GotScroll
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
                barUpdate = Sidebar.updateActiveLink internalLink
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

        ( GotBlogMsg subMsg, Blog blogModel ) ->
            let
                ( model_, cmd) = Blog.update subMsg blogModel
                                    |> updateWith model Blog GotBlogMsg
                updatedContentModel = case model_.page of
                                           Blog updatedBlogModel
                                               -> updatedBlogModel.contentModel
                                           _
                                               -> blogModel.contentModel
            in
                ( { model_ | contentModel = Just updatedContentModel  }
                , cmd
                )

        ( GotNotesMsg subMsg, Notes notesModel ) ->
            let
                ( model_, cmd) = Notes.update subMsg notesModel
                                    |> updateWith model Notes GotNotesMsg
                updatedContentModel = case model_.page of
                                           Notes updatedNotesModel
                                               -> updatedNotesModel.contentModel
                                           _
                                               -> notesModel.contentModel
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
     -- scrollEventListener (\_ -> GotScroll)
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
        Blog blogModel
            -> Blog.view blogModel
                 |> Html.map GotBlogMsg
        Notes notesModel
            -> Notes.view notesModel
                 |> Html.map GotNotesMsg
        Socials socialsModel
            -> Socials.view socialsModel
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
