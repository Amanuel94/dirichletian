module Main exposing (main)

-- import Pages.Home as Home exposing (..)
import Browser exposing (..)
import Browser.Navigation as Nav
import Url exposing (Url)
import Html exposing (..)
import Json.Decode exposing (Value)

import Common exposing (Msg, Link)
import Components.Body as Body 
import Components.Sidebar as Sidebar
import Pages.Home.Home as Home
import Route

type alias Data  =
    { bodyModel : Body.Model
    , barModel : Sidebar.Model -- because it is to be extended
    }

type Model
    = Redirect Data
    | NotFound Data
    | Home Home.Model

init : Value -> Url -> Nav.Key -> (Model, Cmd Msg) 
init flags url navKey =
    
-- init flags url navKey =
--     let
--         bodyInit = Body.init flags
--         barModel = Sidebar.init
--         homeInit = Home.init flags
--     in
--         case bodyInit of
--             (bodyModel, _) ->
--                 case homeInit of
--                     (homeModel, _) -> ( Model
--                                            homeModel
--                                            bodyModel
--                                            barModel
--                                       , Cmd.none)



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
    , body = [ Sidebar.view model.barModel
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
