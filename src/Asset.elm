module Asset exposing (Image, loading, decoration, src)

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
