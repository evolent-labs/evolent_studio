return {
    Ace = 'evolent.studio',
    Command = 'evstudio',
    Accent = '#C3FF00',

    StudioSpot = vector3(-3500.0, -3500.0, 300.0),
    StudioSet = { x = -3500.0, y = -3000.0, z = 800.0, h = 0.0 },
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
    OwnWorld = true,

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
            Faces = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 42, 43, 44 },
            Pose = { dict = 'move_m@generic', clip = 'idle' },
            Fitted = {
                [11] = { [0] = 0, [1] = 0, [2] = 2, [3] = 14, [4] = 14, [5] = 5, [6] = 14, [7] = 14, [8] = 8, [9] = 0, [10] = 14, [12] = 12, [13] = 11, [14] = 12 },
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
            Faces = { 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 45 },
            Pose = { dict = 'move_f@generic', clip = 'idle' },
            Fitted = {
                [11] = { [1] = 1, [3] = 3, [9] = 9, [100] = 15 },
            },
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
                below = 0.5,
            },
            back = {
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
                below = 0.5,
                turn = 180,
            },
            legs = {
                bones = { 'SKEL_Pelvis', 'SKEL_L_Thigh', 'SKEL_R_Thigh', 'SKEL_L_Foot', 'SKEL_R_Foot', 'SKEL_L_Toe0', 'SKEL_R_Toe0' },
                pad = 0.1,
                above = 0.08,
            },
            feet = { bones = { 'SKEL_L_Foot', 'SKEL_R_Foot', 'SKEL_L_Toe0', 'SKEL_R_Toe0' }, pad = 0.08, above = 0.16 },
            ears = { bones = { 'SKEL_Head' }, shift = { 0.075, 0.0, 0.02 }, pad = 0.06, turn = -110 },
            leftWrist = { bones = { 'SKEL_L_Hand' }, pad = 0.11, above = -0.05, below = 0.1 },
            rightWrist = { bones = { 'SKEL_R_Hand' }, pad = 0.11, above = -0.05, below = 0.1, turn = -60 },
        },

        Components = {
            [1] = { region = 'head', keep = { 2 }, bare = true, on = 'head' },
            [2] = { region = 'head', keep = {}, bare = true, on = 'head' },
            [3] = { region = 'chest', keep = {}, hideHead = true, bare = true, on = 'torso' },
            [4] = { region = 'legs', keep = { 6 }, hideHead = true, on = 'legs' },
            [5] = { region = 'back', keep = { 3 }, hideHead = true, bare = true, on = 'torso' },
            [6] = { region = 'feet', keep = {}, hideHead = true, on = 'feet' },
            [7] = { region = 'chest', keep = { 3 }, hideHead = true, bare = true, on = 'torso' },
            [8] = { region = 'chest', keep = { 3 }, hideHead = true, bare = true, on = 'torso' },
            [9] = { region = 'chest', keep = { 3 }, hideHead = true, bare = true, on = 'torso' },
            [10] = { region = 'chest', keep = { 3, 11 }, hideHead = true, bare = true, on = 'torso' },
            [11] = { region = 'chest', keep = { 3 }, hideHead = true, bare = true, on = 'torso' },
        },

        PedProps = {
            [0] = { region = 'head', keep = { 2 }, bare = true, on = 'head' },
            [1] = { region = 'head', keep = { 2 }, bare = true, on = 'head' },
            [2] = { region = 'ears', keep = { 2 }, bare = true, on = 'head' },
            [6] = { region = 'leftWrist', keep = { 3 }, crop = true, covers = 'torso', on = 'wrist' },
            [7] = { region = 'rightWrist', keep = { 3 }, crop = true, covers = 'torso', on = 'wrist' },
        },

        Skins = {
            { id = 'light', name = 'Light', colour = '#e3ad96', male = { 0, 0, 0.0 }, female = { 21, 21, 0.0 } },
            { id = 'fair', name = 'Fair', colour = '#d8a283', male = { 0, 6, 0.5 }, female = { 21, 27, 0.5 } },
            { id = 'golden', name = 'Golden', colour = '#cd9671', male = { 6, 6, 0.0 }, female = { 27, 27, 0.0 } },
            { id = 'olive', name = 'Olive', colour = '#b37b63', male = { 4, 4, 0.0 }, female = { 25, 25, 0.0 } },
            { id = 'brown', name = 'Brown', colour = '#a5684e', male = { 8, 8, 0.0 }, female = { 29, 29, 0.0 } },
            { id = 'deep', name = 'Deep', colour = '#87583f', male = { 8, 2, 0.5 }, female = { 29, 23, 0.5 } },
            { id = 'dark', name = 'Dark', colour = '#69463e', male = { 2, 2, 0.0 }, female = { 23, 23, 0.0 } },
        },
        HairColours = { 0, 4, 6, 8, 11, 14, 18, 22, 27, 29 },

        ExpressionOrder = { 'neutral', 'happy', 'angry', 'serious', 'pained' },
        Expressions = {
            neutral = 'pose_normal_1',
            happy = 'mood_happy_1',
            angry = 'pose_angry_1',
            serious = 'pose_aiming_1',
            pained = 'pose_injured_1',
        },

        Poses = {
            wrist = { dict = 'anim@heists@ornate_bank@grab_cash', clip = 'grab', flag = 49, phase = 0.5 },
        },

        Covers = {
            torso = { { Bone = 'SKEL_Spine3', Lift = -0.1, Width = 0.44, Depth = 0.34, Height = 0.8 } },
        },

        HeadCover = {
            { Lift = 0.035, Forward = 0.02, Width = 0.22, Depth = 0.28, Height = 0.32 },
            { Lift = -0.11, Forward = -0.02, Width = 0.16, Depth = 0.17, Height = 0.25 },
        },
    },
}
