module Common exposing (..)

import Html exposing (Html)
import Url exposing (Url)
import Browser

type Msg
    = ChangedUrl Url
    | ClickedLink Browser.UrlRequest
    | GotLinkUpdate String
    
type alias HtmlDoc =
    { title : String
    , content : List (Html Msg) 
    }

type alias Link =
    { link : String
    , current : Bool
    }

type alias About =
    { title : String
    , subtitle : String
    , about : String
    , interests : List String
    } 
