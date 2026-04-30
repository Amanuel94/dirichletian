module Utils exposing (..)


isJust : Maybe a -> Bool 
isJust ma =
    case ma of
        Just _  -> True
        Nothing -> False
