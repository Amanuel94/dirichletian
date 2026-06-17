module Common exposing (..)

import Html exposing (Html)
import Url exposing (Url)
import Browser    

type alias Link =
    { link : String
    , current : Bool
    }


metaFilename : String
metaFilename = "index_meta.yaml"
