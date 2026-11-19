![Evolent Studio](https://i.ibb.co/Mx5YdwsQ/evolent-photo-studio-1600x440.webp)

<h1 align="center">Evolent Studio</h1>

A photo studio for FiveM. Admins take cut-out pictures of vehicles in game, and other resources show them in their menus, phone apps and websites.

Admins photograph each vehicle model once, and the photo shows every owner's own paint. Each car looks like the one the player owns, without a picture for every colour. Players never send pictures, so they cannot fake them, and every photo is the same quality.

![The studio editor](.github/assets/studio.webp)

## What it's for

Vanilla image packs leave out addon cars, show every car in one colour and come in mixed styles. Making pictures by hand takes a screenshot and an edit per model. The studio photographs every model in one queue run with the same camera, light and frame.

- **The player's own car.** Garages, impounds, phone apps and MDT lookups show the car in the owner's paint.
- **Catalogues.** Dealerships, rentals, job vehicles and boosting contracts get a photo of every model, addon cars included.
- **Outside the game.** Uploads give every photo a link for your website, store or Discord.
- **Branded pictures.** Saved styles add your background, texts and logo for update posts and adverts.

## Features

- A studio menu with live preview: camera angles, light, backgrounds, shadows, reflections, texts and logos.
- Photos in an empty studio with the background cut out, or in a real place on the map.
- A queue that photographs every vehicle on the server in one go.
- Saved styles, so every photo for a garage, dealership or Discord looks the same.
- Exports for other resources, and uploads to Fivemanage, Discord or the server folder.

<table>
  <tr>
    <td width="33%"><img src=".github/assets/vehicles.webp" alt="Vehicle list"></td>
    <td width="33%"><img src=".github/assets/gallery.webp" alt="Gallery"></td>
    <td width="33%"><img src=".github/assets/queue.webp" alt="Queue"></td>
  </tr>
  <tr>
    <td align="center">Every vehicle on the server</td>
    <td align="center">The gallery, repainted live</td>
    <td align="center">The queue at work</td>
  </tr>
</table>

## Props and clothes

The studio also photographs props and clothes. Each one gets a single cut out picture with the same look as the vehicles: background, shadow, texts, logos, colour and size. There is no paint to change, so a picture is taken on a black and on a white backdrop and cut out from the two.

- **Props** are any object model, game props or your own. List them in `config.lua` under `Props`, or add one by its model name on the Props page.
- **Clothes** are worn by the freemode ped of each gender in a plain base outfit. Pick a gender and a category on the Clothes page, the drawables are read in game. Photograph a range, with or without every texture.
- **Worn by** in the Clothes layer of the Studio chooses who is in the picture. **Person** is the freemode ped, shown as the part of the body the piece belongs to: a top on the torso and arms, trousers on the legs, a hat on the head. **Item only** hides the body, so the picture shows the piece alone; hats, glasses, masks and hair are told from the head by one more shot without the piece. **Mannequin** puts the piece on a plain shop form in a colour you pick: a head for hats, a torso for tops, legs for trousers, lower legs for shoes, an arm for watches. **Mannequin form** in the Clothes layer picks another form, such as the full body or the torso with the head on, for male and female pieces apart; a form that does not carry the piece is skipped. It needs the resource `evolent_studio_mannequin` 0.4.0 or newer started, without it the choice is greyed out. A piece keeps its name whoever wears it, so taking it again replaces the picture.

### Icons and light

- **Icon** in the Photo layer makes the square picture that inventories and clothing menus use. The prop or the piece sits in the middle with the same room on every side, the background is see-through and the picture is saved without loss, 512 or 1024 pixels wide.
- **Studio lights** in the Light layer put soft white lights around the subject, sized to it. Vehicles have their own strength, apart from props and clothes: their lights grow with the size of the car, fill the grille, the cabin and the wheel arches and put a small sheen on the paint. Strength 0 turns them off.
- **Sharpness** and **Smooth edges** in the Photo layer keep small pictures crisp and their outline clean. Every kind starts with some sharpness, vehicles with a little less.

Glass stays see-through and no colour of a prop or a piece is lost, because the picture is cut out from two backdrops and not from one key colour.

Pictures are saved in the `evolent_studio_images` table. Props are named by their model, clothes by gender, category, drawable and texture:

| Name | What it is |
| --- | --- |
| `prop_bench_01a` | A prop |
| `male_11_15_0` | Male, component 11 (tops), drawable 15, texture 0 |
| `female_prop_0_3_0` | Female, prop 0 (hats), drawable 3, texture 0 |

Components: masks 1, hair 2, arms 3, legs 4, bags 5, shoes 6, accessories 7, undershirts 8, body armour 9, decals 10, tops 11. Props: hats 0, glasses 1, ears 2, watches 6, bracelets 7.

The Server folder upload saves them to `photos/props/<model>.<ext>` and `photos/clothing/<name>.<ext>`.

### Exports

```lua
exports.evolent_studio:GetImageUrl('prop', 'prop_bench_01a')
exports.evolent_studio:HasImage('clothing', 'male_11_15_0')
exports.evolent_studio:GetImageVersion('clothing', 'male_11_15_0')
```

These are server exports. On the client, `exports.evolent_studio:GetImage(kind, name, cb)` gives the picture as a data URL, or nil when there is none.

### Config

- `Props`: prop models that always show on the Props page.
- `OwnWorld`: while the studio is open the player is moved into a routing bucket of their own, where the game makes no peds or traffic, so nobody walks into a photo. Set it to `false` if another resource of yours manages routing buckets and must not be overruled.
- `Clothes.Male` and `Clothes.Female`: the ped model, the face, the pose and the base outfit. `Base` lists the drawable of each component that the ped wears under the piece, the usual "nothing worn" values: arms 15, undershirt 15 (male) or 14 (female), tops 15, legs 21 (male) or 15 (female), shoes 34 (male) or 35 (female). Change them when your clothing packs use other numbers. `Fitted` lists the arms that go under a base game top; add-on tops bring their own from the game data. `Mannequin` holds the heights of the flat caps of the forms above the feet of the ped, for the covers. `Mannequin.Pieces` names single pieces that stand differently on the mannequin: `boots` for shoes with a shaft, `none` for pieces that bring their own skin and are shown without a form.
- `Clothes.Expressions`: the still face of a person in a photo, by the name the page offers (`ExpressionOrder`), each a facial pose clip of the game. The mannequin and Item only always use the resting face.
- `Clothes.Regions`: the part of the body the camera frames, from the bones listed, with `pad` metres around them, `above` and `below` for extra room, `shift` to move the frame off the bones (right, forward, up) and `turn` to look from the side or the back.
- `Clothes.Components` and `Clothes.PedProps`: the region of each category, `keep` to show only those components and the head, `hideHead` to cover the head in the backdrop colour, `bare` for pieces on the head that Item only cuts out with a shot without the piece, `crop` to cut the picture to the region, `covers` for a set of `Clothes.Covers` that hides what stands behind the piece on a person, `on` for the body part a mannequin form has to carry, `fit` for the slim form under clothes or the one with ankles for shoes, `side` for the arm of a wrist piece and `pose` for a pose from `Clothes.Poses`.
- `Clothes.HeadCover` and `Clothes.Covers`: rounded covers drawn in the backdrop colour, each with its size and its place from a bone in metres (the head bone unless `Bone` names another). `HeadCover` hides the head and the neck, `Covers` holds the sets a category can ask for, such as the torso behind a watch.
- `Clothes.Mannequin`: the models, bones and texture of the mannequin forms, the `Forms` the menu offers with the body parts each one carries, the `Usual` form of each body part and the level `Covers` in the backdrop colour, such as the one over the real head above the neck cap of the torso. A form the running resource does not have is left out of the menu. `HeadAlone` lists the head models for hats, glasses, masks, hair and ear pieces, the first one the resource has is used: that head is photographed on its own with the ped not drawn, and the piece is laid over it from the shots with and without the piece, so the picture shows the whole display head down to its flat cut.

The camera of a clothing category can be kept in the Studio tab. It is used for that category of both genders until the other gender gets its own.

## Requirements

- [ox_lib](https://github.com/overextended/ox_lib)
- [oxmysql](https://github.com/overextended/oxmysql)
- [screencapture](https://github.com/itschip/screencapture) or [screenshot-basic](https://github.com/citizenfx/screenshot-basic)

## Download

Get the latest version from [Releases](https://github.com/evolent-labs/evolent_studio/releases/latest). The release includes the built menu. A clone of the repository does not.

## Documentation

Installation, configuration and exports are covered in the [Evolent Studio documentation](https://docs.evolent.dev/studio).

## Discord

Join our [Discord](https://discord.gg/aA57M62Nw7) for support or to share feedback.

## License

Evolent Studio is licensed under the MIT License. See [LICENSE](LICENSE) for details.
