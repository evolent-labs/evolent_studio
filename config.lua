return {
    Ace = 'evolent.studio',
    Command = 'evstudio',
    Accent = '#C3FF00',

    StudioSpot = vector3(-3500.0, -3500.0, 300.0),
    PreviewModel = 'sultanrs',

    Studio = {
        Rotation = 35,
        Height = 8,
        Fov = 40,
        Lights = false,
        RoofDown = false,
        Plate = 'EVOLENT',
        Width = 800,
    },

    MaxLayerKB = 800,

    Garages = {
        { id = 'garage2', name = '2 car garage', x = 173.2, y = -1004.9, z = -99.0, h = 0.0 },
        { id = 'garage6', name = '6 car garage', x = 198.2, y = -1000.8, z = -99.0, h = 0.0 },
        { id = 'garage10', name = '10 car garage', x = 228.6, y = -992.5, z = -99.0, h = 180.0 },
    },

    Images = {},

    Props = {},

    Clothes = {
        Male = {
            Model = 'mp_m_freemode_01',
            Face = 0,
            Pose = { dict = 'move_m@generic', clip = 'idle' },
            Fitted = {
                [11] = { [0] = 0, [1] = 0, [5] = 5, [9] = 0 },
            },
            Base = {
                [1] = 0,
                [2] = 0,
                [3] = 15,
                [4] = 21,
                [5] = 0,
                [6] = 34,
                [7] = 0,
                [8] = 15,
                [9] = 0,
                [10] = 0,
                [11] = 15,
            },
        },
        Female = {
            Model = 'mp_f_freemode_01',
            Face = 21,
            Pose = { dict = 'move_f@generic', clip = 'idle' },
            Base = {
                [1] = 0,
                [2] = 0,
                [3] = 15,
                [4] = 15,
                [5] = 0,
                [6] = 35,
                [7] = 0,
                [8] = 14,
                [9] = 0,
                [10] = 0,
                [11] = 15,
            },
        },

        Regions = {
            head = { bones = { 'SKEL_Head', 'SKEL_Neck_1' }, pad = 0.14, above = 0.16 },
            chest = {
                bones = {
                    'SKEL_Neck_1',
                    'SKEL_L_Clavicle',
                    'SKEL_R_Clavicle',
                    'SKEL_L_UpperArm',
                    'SKEL_R_UpperArm',
                    'SKEL_L_Hand',
                    'SKEL_R_Hand',
                    'SKEL_Pelvis',
                },
                pad = 0.12,
                below = 0.1,
            },
            back = {
                bones = { 'SKEL_Neck_1', 'SKEL_L_Clavicle', 'SKEL_R_Clavicle', 'SKEL_Pelvis' },
                pad = 0.14,
                turn = 180,
            },
            legs = {
                bones = { 'SKEL_Pelvis', 'SKEL_L_Thigh', 'SKEL_R_Thigh', 'SKEL_L_Foot', 'SKEL_R_Foot', 'SKEL_L_Toe0', 'SKEL_R_Toe0' },
                pad = 0.1,
                above = 0.08,
            },
            feet = { bones = { 'SKEL_L_Foot', 'SKEL_R_Foot', 'SKEL_L_Toe0', 'SKEL_R_Toe0' }, pad = 0.08, above = 0.06 },
            leftWrist = { bones = { 'SKEL_L_Hand' }, pad = 0.11 },
            rightWrist = { bones = { 'SKEL_R_Hand' }, pad = 0.11, turn = -70 },
        },

        Components = {
            [1] = { region = 'head', keep = { 2 }, bare = true },
            [2] = { region = 'head', keep = {}, bare = true },
            [3] = { region = 'chest', keep = {}, hideHead = true },
            [4] = { region = 'legs', keep = { 6 }, hideHead = true },
            [5] = { region = 'back', keep = { 3 }, hideHead = true },
            [6] = { region = 'feet', keep = {}, hideHead = true },
            [7] = { region = 'chest', keep = { 3 }, hideHead = true },
            [8] = { region = 'chest', keep = { 3 }, hideHead = true },
            [9] = { region = 'chest', keep = { 3 }, hideHead = true },
            [10] = { region = 'chest', keep = { 3, 11 }, hideHead = true },
            [11] = { region = 'chest', keep = { 3, 8, 10 }, hideHead = true },
        },

        PedProps = {
            [0] = { region = 'head', keep = { 2 }, bare = true },
            [1] = { region = 'head', keep = { 2 }, bare = true },
            [2] = { region = 'head', keep = { 2 }, bare = true },
            [6] = { region = 'leftWrist', pose = 'wrist', keep = { 3 }, crop = true },
            [7] = { region = 'rightWrist', pose = 'wrist', keep = { 3 }, crop = true },
        },

        Poses = {
            wrist = { dict = 'anim@heists@ornate_bank@grab_cash', clip = 'grab', flag = 49, phase = 0.5 },
        },

        HeadCover = {
            { Lift = 0.035, Forward = 0.02, Width = 0.22, Depth = 0.28, Height = 0.32 },
            { Lift = -0.11, Forward = -0.02, Width = 0.16, Depth = 0.17, Height = 0.25 },
        },
    },
}
