module Components.Card exposing (..)

import Html exposing (Html, div, ul, li, i, h2, text, a, p, span)
import Html.Attributes exposing (class, href, id)

import Common exposing (..)
import Utils.DateUtils  exposing (formatYmd)
import Components.EmptyElement as EmptyElement

type alias Model =
    { title : String
    , date : String
    , subtitle : String
    , subtitle2 : Maybe String
    , status : Maybe String
    , ref : Maybe String
    , tags : List String
    , slug : String
    }


view : String -> Model -> Html msg
view base model =
    div [ class "card", id model.slug]
        [ h2 [ class "card-title" ] [ a [ href (base ++ model.slug) ][text model.title ] ]
        , div [ class "card-date" ] [ text (formatYmd model.date) ]
        , div [ class "card-subtitle" ] [ text model.subtitle ]
        , div [ class "card-subtitle2" ] << List.singleton << text
              |> htmlWithMaybe model.subtitle2

        , div [ class "card-section" ] [ 
             div [ class "card-status" ] << List.singleton << text 
                |> htmlWithMaybe model.status

            , htmlWithMaybe (Maybe.map (\_ -> "|") model.status) (\s -> text s)
            , div [ class "card-link" ] << List.singleton
                << (\s -> a [ href s ] [ text "View Source" ]) 
                |> htmlWithMaybe model.ref
            ]

        , ul [ class "card-tags" ] ( model.tags
                                         |>  List.map (\tag -> a [ href (base ++ "?q=" ++ tag) ][ text ("#" ++ tag)])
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
