module Components.Card exposing (..)

import Html exposing (Html, div, ul, li, i, h2, text, a, p)
import Html.Attributes exposing (class, href)
import Html.Events exposing (onClick)

import Common exposing (..)
import Components.EmptyElement as EmptyElement

type alias Model =
    { title : String
    , subtitle : String
    , subtitle2 : Maybe String
    , status : Maybe String
    , ref : Maybe String
    , tags : List String
    , slug : String
    }


view : (String -> msg) -> Model -> Html msg
view e model =
    div [ class "card", onClick (e model.slug) ]
        [ h2 [ class "card-title" ] [ text model.title ]
        , div [ class "card-subtitle" ] [ text model.subtitle ]
        , div [ class "card-subtitle2" ] << List.singleton << text
              |> htmlWithMaybe model.subtitle2

        , div [ class "card-section" ] [ 
             div [ class "card-status" ] << List.singleton << text 
                |> htmlWithMaybe model.status

            , text "|"
            , div [ class "card-link" ] << List.singleton
                << (\s -> a [ href s ] [ text "View Source" ]) 
                |> htmlWithMaybe model.ref
            ]

        , ul [ class "card-tags" ] ( model.tags
                                         |>  List.map (text << (++) "#")
                                         |>  List.map List.singleton 
                                         |>  List.map (li [ class "card-tag" ])
                                   )
        ]

htmlWithMaybe : Maybe String -> (String -> Html msg) -> Html msg
htmlWithMaybe maybeStr wrapper =
    let
        maybeHtml = Maybe.map wrapper maybeStr
    in
        Maybe.withDefault EmptyElement.view maybeHtml
