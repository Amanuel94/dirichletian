module Main exposing (main)

-- import Pages.Home as Home exposing (..)
import Browser exposing (..)
import Browser.Navigation as Nav
import Url exposing (Url)
import Html exposing (..)

import Common exposing (Msg)
import Components.Body as Body 
import Pages.Home.Home as Home
import Pages.Home.HomeModel as HomeModel

type alias Model  =
    { homeModel: HomeModel.Model 
    }

init : () -> Url -> Nav.Key -> (Model, Cmd Msg) 
init _ url navKey =
    ({ homeModel =
          { recentItems = ["item 1", "item 2"]
          }
     }, Cmd.none)



update : Msg -> Model -> (Model, Cmd Msg)
update msg model = 
    case (msg, model) of
        (_, m) -> (m , Cmd.none)

subscriptions : Model -> Sub Msg
subscriptions model =
    Sub.none

view : Model -> Document Msg
view model =
    { title = "dirichletian"
    , body = [Body.view (Home.view model.homeModel)]
    }


main : Program () Model Msg
main =
    Browser.application 
        { init = init
        , update = update
        , onUrlRequest = Common.ClickedLink
        , onUrlChange = Common.ChangedUrl
        , subscriptions = subscriptions
        , view = view
        }
