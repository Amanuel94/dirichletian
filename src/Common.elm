module Common exposing (..)

import Html exposing (Html)
import Url exposing (Url)
import Browser    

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
