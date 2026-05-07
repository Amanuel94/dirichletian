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
import Pages.Home.Home as Home
import Pages.NotFound as NotFound
import Route exposing (Route)

type alias Data  =
    { bodyModel : Body.Model
    , barModel : Sidebar.Model -- because it is to be extended
    , about : Home.Model
    , decoration : String
    }

type Page
    = NotFound
    | Home Home.Model

type alias Model =
    { data : Data
    , page : Page
    , key : Nav.Key
    }

init : Value -> Url -> Nav.Key -> (Model, Cmd Msg) 
init flags url navKey =
    let

        homeInit = Home.init flags navKey
        barInit = Sidebar.init (url.path)
        bodyInit = Body.init flags
        decoration = Decoration.decodeDecoration flags

        data = Data bodyInit barInit homeInit decoration

    in
    changeRouteTo (Route.fromUrl url) data navKey 
    

changeRouteTo : Maybe Route -> Data -> Nav.Key -> (Model, Cmd Msg)
changeRouteTo maybeRoute data navKey =
    let
        model = Model data 
    in
    case maybeRoute of
       Nothing -> (model NotFound <| navKey, Cmd.none)
       Just Route.Home -> ( model (Home data.about) navKey, Cmd.none )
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
            changeRouteTo (Route.fromUrl url) model.data model.key

        GotLinkUpdate link ->
            let
                data = model.data
                barUpdate = Sidebar.update (GotLinkUpdate link) (data.barModel)
            in
                case barUpdate of
                    (barModel, cmd) ->
                        ( { model | data = { data | barModel = barModel } }
                        , cmd
                        )


subscriptions : Model -> Sub Msg
subscriptions _ =
    Sub.none

view : Model -> Document Msg
view model =
    { title = "dirichletian"
    , body = [ Sidebar.view model.data.barModel
             , Body.view model.data.bodyModel (getPageView model) 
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
