module Pages.Home.Common exposing (..)

type alias Model =
    { title : String
    , subtitle : String
    , about : String
    , interests : List String
    , recentItems : List String
    } 
