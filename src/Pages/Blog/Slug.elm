module Pages.Blog.Slug exposing (Slug, decoder, toString, urlParser)

import Json.Decode as Decode exposing (Decoder, maybe)
import Url.Parser exposing (Parser)



-- TYPES


type Slug
    = Slug (Maybe String)



-- CREATE


urlParser : Parser (Slug -> a) a
urlParser =
    Url.Parser.custom "SLUG" (\str ->
                                  case str of
                                      "" -> Just (Slug Nothing)
                                      s -> Just (Slug <| Just s)
                             )


decoder : Decoder Slug
decoder =
    Decode.map Slug (Decode.maybe Decode.string)



-- TRANSFORM


toString : Slug -> String
toString (Slug maybeStr) =
    case maybeStr of
        Just s -> s
        Nothing -> ""
