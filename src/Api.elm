module Api exposing (..)

import Http


-- fetchs HTML/YAML content from specified url
fetch : (String -> msg) -> String -> Cmd msg
fetch t url = 
    Http.request
        { method = "GET"
        , headers = []
        , url = url
        , body = Http.emptyBody
        , expect = Http.expectString (t << Result.withDefault "")    
        , timeout = Nothing
        , tracker = Nothing
        }
