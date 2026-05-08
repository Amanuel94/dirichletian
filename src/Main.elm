module Main exposing (main)

-- import Pages.Home as Home exposing (..)
import Browser exposing (..)
import Browser.Navigation as Nav
import Url exposing (Url)
import Html exposing (..)
import Json.Decode exposing (Value)

import Common exposing (..)
import Components.Body as Body 
import Components.Sidebar as Sidebar
import Components.Decoration as Decoration
import Pages.Home.Home as Home exposing (decodeAbout)
import Pages.NotFound as NotFound
import Route exposing (Route)

type alias Components  =
    { body : Body.Model
    , bar : Sidebar.Model -- because it is to be extended
    }

type Page
    = NotFound
    | Home Home.Model

type alias Model =
    { components : Components
    , about: About
    , page : Page
    , key : Nav.Key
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
    changeRouteTo (Route.fromUrl url) components about navKey 
    

changeRouteTo : Maybe Route -> Components -> About -> Nav.Key -> (Model, Cmd Msg)
changeRouteTo maybeRoute components about navKey =
    let
        model = Model components about
        homeModel = Home.init about navKey
    in
    case maybeRoute of
       Nothing -> (model NotFound <| navKey, Cmd.none)
       Just Route.Home -> ( model (Home homeModel) navKey, Cmd.none )
       Just _ -> (model NotFound <| navKey, Cmd.none)
                 
        

update : Msg -> Model -> (Model, Cmd Msg)
update msg model = 
    case msg of
        Common.ClickedLink urlRequest ->
            case urlRequest of
                Internal url ->
                    ( model
                    , Nav.pushUrl model.key (Url.toString url)
                    )

                External url ->
                    ( model
                    , Nav.load url
                    )
        Common.ChangedUrl url ->
            changeRouteTo (Route.fromUrl url) model.components model.about model.key

        GotLinkUpdate link ->
            let
                components = model.components
                barUpdate = Sidebar.update (GotLinkUpdate link) (components.bar)
            in
                case barUpdate of
                    (bar, cmd) ->
                        ( { model | components = { components | bar = bar } }
                        , cmd
                        )


subscriptions : Model -> Sub Msg
subscriptions _ =
    Sub.none

view : Model -> Document Msg
view model =
    { title = "dirichletian"
    , body = [ Sidebar.view model.components.bar
             , Body.view model.components.body (getPageView model) 
             ]
    }

getPageView : Model -> Html Msg
getPageView model =
    case model.page of
        Home homeModel -> Home.view homeModel
        NotFound -> NotFound.view     


main : Program Value Model Msg
main =
    Browser.application 
        { init = init
        , update = update
        , onUrlRequest = Common.ClickedLink
        , onUrlChange = Common.ChangedUrl
        , subscriptions = subscriptions
        , view = view
        }
