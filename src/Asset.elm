module Asset exposing (Image, loading, decoration, src, homeDecoration)

import Html exposing (Attribute, Html)
import Html.Attributes as Attr


type Image
    = Image String



-- IMAGES


error : Image
error =
    image "error.jpg"


loading : Image
loading =
    image "infinite-spinner.svg"

-- homeDecoration : Image
-- homeDecoration =
--     image "dirichlet-contour.png"

homeDecoration : Image
homeDecoration =
    image "dirichlet-portrait-trace-slow.gif"

decoration : String -> Image
decoration filename =
    image filename

image : String -> Image
image filename =
    Image ("/img/" ++ filename)



-- USING IMAGES


src : Image -> Attribute msg
src (Image url) =
    Attr.src url
