module Route exposing (Route(..) , fromUrl, href, replaceUrl, routeToTask, root)

import Browser.Navigation as Nav
import Html exposing (Attribute)
import Html.Attributes as Attr
import Url exposing (Url)
import Url.Parser as Parser exposing ((</>), (<?>), Parser, oneOf, s, string)
import Url.Parser.Query as Query
import Task

-- ROUTING


type Route
    = Home
    | Projects (Maybe String) (Maybe String)
    | Blog (Maybe String) (Maybe String)
    | Notes (Maybe String) (Maybe String)
    | Socials


parser : Parser (Route -> a) a
parser =
    oneOf
        [ Parser.map Home Parser.top
        , Parser.map (Projects Nothing) (s "projects" <?> Query.string "q" )
        , Parser.map (\r-> Projects (Just r) Nothing ) (s "projects" </> string)
        , Parser.map (\r p -> Projects (Just r) (if p == "" then Nothing else (Just p))) (s "projects" </> string </> string )
        , Parser.map (Blog Nothing) (s "projects" <?> Query.string "q" )
        , Parser.map (\r-> Blog (Just r) Nothing ) (s "projects" </> string)
        , Parser.map (\r p -> Blog (Just r) (if p == "" then Nothing else (Just p))) (s "projects" </> string </> string )
        , Parser.map (Notes Nothing) (s "projects" <?> Query.string "q" )
        , Parser.map (\r-> Notes (Just r) Nothing ) (s "projects" </> string)
        , Parser.map (\r p -> Notes (Just r) (if p == "" then Nothing else (Just p))) (s "projects" </> string </> string )
        , Parser.map Socials (s "socials")
        ]



-- PUBLIC HELPERS


href : Route -> Attribute msg
href targetRoute =
    Attr.href (routeToString targetRoute)


replaceUrl : Nav.Key -> Route -> Cmd msg
replaceUrl key route =
    Nav.replaceUrl key (routeToString route)


fromUrl : Url -> Maybe Route
fromUrl url =
      url
        |> Parser.parse parser

root : Route -> String
root route =
    route
        |> routeToPieces
        |> List.take 1
        |> List.head
        |> Maybe.withDefault "notfound"
        |> (++) "/"

routeToTask : Route -> Task.Task Never String
routeToTask route =
    -- returns Task.Task Never "/path" where
    -- path is the top-level path only, e.g,
    -- /blog for /blog/slug
    root route
        |> Task.succeed

-- -- INTERNAL


routeToString : Route -> String
routeToString page =
    String.join "/" (routeToPieces page)


routeToPieces : Route -> List String
routeToPieces page =
    case page of
        Home ->
            []
        Projects maybeStr _ ->
            case maybeStr of
                Just str -> [ "projects", str ]
                Nothing -> [ "projects" ]
        Blog maybeStr _ ->
            case maybeStr of
                Just str -> [ "blog", str ]
                Nothing -> [ "blog" ]
        Notes maybeStr _ ->
            case maybeStr of
                Just str -> [ "notes", str ]
                Nothing -> [ "notes" ]
        Socials ->
            ["socials"]
