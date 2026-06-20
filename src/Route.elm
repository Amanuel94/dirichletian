module Route exposing (Route(..), ContentPage(..) , fromUrl, href, replaceUrl, routeToTask, root)

import Browser.Navigation as Nav
import Html exposing (Attribute)
import Html.Attributes as Attr
import Url exposing (Url)
import Url.Parser as Parser exposing ((</>), (<?>), Parser, oneOf, s, string)
import Url.Parser.Query as Query
import Task

-- ROUTING

type ContentPage = Projects | Blog | Notes
type Route
    = Home
    | ContentRoute ContentPage (Maybe String) (Maybe String)
    | Socials


parser : Parser (Route -> a) a
parser =
    oneOf
        [ Parser.map Home Parser.top
        , Parser.map (ContentRoute Projects Nothing) (s "projects" <?> Query.string "q" )
        , Parser.map (\r-> ContentRoute Projects (Just r) Nothing ) (s "projects" </> string)
        , Parser.map (\r p -> ContentRoute Projects (Just r) (if p == "" then Nothing else (Just p))) (s "projects" </> string </> string ) , Parser.map Socials (s "socials")
        , Parser.map (ContentRoute Blog Nothing) (s "blog" <?> Query.string "q" )
        , Parser.map (\r-> ContentRoute Blog (Just r) Nothing ) (s "blog" </> string)
        , Parser.map (\r p -> ContentRoute Blog (Just r) (if p == "" then Nothing else (Just p))) (s "blog" </> string </> string ) , Parser.map Socials (s "socials")
        , Parser.map (ContentRoute Notes Nothing) (s "notes" <?> Query.string "q" )
        , Parser.map (\r-> ContentRoute Notes (Just r) Nothing ) (s "notes" </> string)
        , Parser.map (\r p -> ContentRoute Notes (Just r) (if p == "" then Nothing else (Just p))) (s "notes" </> string </> string ) , Parser.map Socials (s "socials")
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
        ContentRoute Projects maybeStr _ ->
            case maybeStr of
                Just str -> [ "projects", str ]
                Nothing -> [ "projects" ]
        ContentRoute Blog maybeStr _ ->
            case maybeStr of
                Just str -> [ "blog", str ]
                Nothing -> [ "blog" ]
        ContentRoute Notes maybeStr _ ->
            case maybeStr of
                Just str -> [ "notes", str ]
                Nothing -> [ "notes" ]
        Socials ->
            ["socials"]
