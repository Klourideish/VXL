# Image Similarity 0.2

Pin `image-similarity@0.2` on game API 0.4. Call `prepare(width, height, rgba, paper, options?)` once for an original and `reference:compare(rgba)` for each finished submission. Pass an RGBA byte buffer with four bytes per pixel and an opaque `#RRGGBB` paper colour.

This model allows one small translation of the entire drawing. Shape compares softened ink mass and directional outline and interior edges. A large mark cannot independently stand in for every nearby part of a scene. Interior contrast distinguishes details such as eyes, a brim or panes, including when the outside outlines are similar. The model handles reversed contrast inside a shape, such as a light window drawn on a dark surface. The fixed coarse composition measure still rewards placing the subject in the right part of the page.

| Report field | Measurement |
| --- | --- |
| `shape` | Soft overlap of the silhouette and the arrangement of its outer and inner edges. |
| `composition` | Unshifted placement of ink across the page. |
| `color` | Colour similarity of the overlapping ink after limited alignment. |
| `edge` | Nearby boundaries with a similar angle and contrast strength. |
| `detail` | Edge match with additional weight on internal contrasts, where present. |
| `score` | Weighted match with adjustments for very sparse, dense or busy submissions. |
| `coverage`, `referenceCoverage` | Fractional page coverage for visible ink. |

The model works offline without a recognition model. It compares structure and placement. Subjects with similar arrangements and contours can still receive some credit. Use the same physical paper dimensions and analysis settings for all players in a match. The default 72-cell longest edge keeps the cost bounded and filters individual pixels at higher paper resolutions. The `tolerance` option controls limited whole-image alignment and the nearby edge search. Prepare and score only when needed for the round.
