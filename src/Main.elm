module Main exposing (main)

-- import Pages.Home as Home exposing (..)
import Browser exposing (..)
import Browser.Navigation as Nav
import Url exposing (Url)
import Html exposing (..)

type alias Model  =
    { placeholder : String
    }

type Msg
    = ChangedUrl Url
    | ClickedLink Browser.UrlRequest
    
init : () -> Url -> Nav.Key -> (Model, Cmd Msg) 
init _ url navKey =
    ({ placeholder = "placeholder" }, Cmd.none)



update : Msg -> Model -> (Model, Cmd Msg)
update msg model = 
    case (msg, model) of
        (_, _) -> ({ model | placeholder = ""}, Cmd.none)

subscriptions : Model -> Sub Msg
subscriptions model =
    Sub.none

view : Model -> Document Msg
view model =
    { title = ""
    , body = [] 
    }


main : Program () Model Msg
main =
    Browser.application 
        { init = init
        , update = update
        , onUrlRequest = ClickedLink
        , onUrlChange = ChangedUrl
        , subscriptions = subscriptions
        , view = view
        }
