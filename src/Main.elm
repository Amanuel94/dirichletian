module Main exposing (main)

-- import Pages.Home as Home exposing (..)
import Browser exposing (..)
import Browser.Navigation as Nav
import Url exposing (Url)
import Html exposing (..)

import Common exposing (Msg)

import Components.Body as Body 
import Components.Sidebar as Sidebar
import Pages.Home.Home as Home
import Pages.Home.HomeModel as HomeModel
import Json.Decode exposing (Value)

type alias Model  =
    { homeModel: HomeModel.Model
    , bodyModel : Body.Model
    }

init : Value -> Url -> Nav.Key -> (Model, Cmd Msg) 
init flags _ _ =
    let
        bodyInit = Body.init flags
        homeModel = HomeModel.Model ["item 1", "item 2"] 
        model = (Model homeModel)
    in
        case bodyInit of
            (bodyModel, cmd) -> (model bodyModel, cmd)



update : Msg -> Model -> (Model, Cmd Msg)
update msg model = 
    case (msg, model) of
        (_, m) -> (m , Cmd.none)

subscriptions : Model -> Sub Msg
subscriptions _ =
    Sub.none

view : Model -> Document Msg
view model =
    { title = "dirichletian"
    , body = [ Sidebar.view (text "sidebar")
             , Body.view model.bodyModel (Home.view model.homeModel)
             ]
    }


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
