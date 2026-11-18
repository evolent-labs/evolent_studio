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
            Mannequin = {
                [6] = { [0] = 'boots', [4] = 'boots', [5] = 'none', [6] = 'boots', [7] = 'boots', [8] = 'boots', [9] = 'boots', [10] = 'boots', [12] = 'boots', [14] = 'boots', [15] = 'boots' },
            },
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
            Pose = { dict = 'move_f@generic', clip = 'idle' },
            Mannequin = {
                [6] = { [0] = 'none', [2] = 'boots', [5] = 'none', [6] = 'none', [7] = 'none', [9] = 'boots', [11] = 'boots', [13] = 'none', [14] = 'none', [15] = 'none' },
            },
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
                bones = { 'SKEL_Neck_1', 'SKEL_L_Clavicle', 'SKEL_R_Clavicle', 'SKEL_Pelvis' },
                pad = 0.14,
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
            [1] = { region = 'head', keep = { 2 }, bare = true, mannequin = 'head' },
            [2] = { region = 'head', keep = {}, bare = true, mannequin = 'head' },
            [3] = { region = 'chest', keep = {}, hideHead = true, mannequin = 'bust' },
            [4] = { region = 'legs', keep = { 6 }, hideHead = true, mannequin = 'legs' },
            [5] = { region = 'back', keep = { 3 }, hideHead = true },
            [6] = { region = 'feet', keep = {}, hideHead = true, mannequin = 'feet' },
            [7] = { region = 'chest', keep = { 3 }, hideHead = true },
            [8] = { region = 'chest', keep = { 3 }, hideHead = true },
            [9] = { region = 'chest', keep = { 3 }, hideHead = true },
            [10] = { region = 'chest', keep = { 3, 11 }, hideHead = true },
            [11] = { region = 'chest', keep = { 3 }, hideHead = true },
        },

        PedProps = {
            [0] = { region = 'head', keep = { 2 }, bare = true, mannequin = 'head' },
            [1] = { region = 'head', keep = { 2 }, bare = true, mannequin = 'head' },
            [2] = { region = 'ears', keep = { 2 }, bare = true, mannequin = 'head' },
            [6] = { region = 'leftWrist', keep = { 3 }, crop = true, covers = 'torso', mannequin = 'leftWrist' },
            [7] = { region = 'rightWrist', keep = { 3 }, crop = true, covers = 'torso', mannequin = 'rightWrist' },
        },

        Mannequin = {
            Models = { male = 'evsm_m_%s', female = 'evsm_f_%s' },
            Texture = { dict = 'evsm_mannequin', name = 'evsm_body_diff' },
            Bones = {
                head = 31086,
                torso = 24818,
                pelvis = 11816,
                upperarm_l = 45509,
                upperarm_r = 40269,
                forearm_l = 61163,
                forearm_r = 28252,
                hand_l = 61007,
                hand_r = 43810,
                thigh_l = 58271,
                thigh_r = 51826,
                calf_l = 63931,
                calf_r = 36864,
                foot_l = 14201,
                foot_r = 52301,
                ankle_l = 14201,
                ankle_r = 52301,
            },
            Sets = {
                head = { 'head', 'torso' },
                bust = { 'head', 'torso_slim' },
                top = { 'head', 'torso_slim', 'upperarm_l_slim', 'upperarm_r_slim', 'forearm_l_slim', 'forearm_r_slim', 'hand_l', 'hand_r' },
                legs = { 'pelvis_slim', 'thigh_l_slim', 'thigh_r_slim', 'calf_l_slim', 'calf_r_slim', 'foot_l', 'foot_r' },
                feet = { 'calf_l', 'calf_r', 'ankle_l', 'ankle_r' },
                boots = { 'calf_l_slim', 'calf_r_slim', 'ankle_l_slim', 'ankle_r_slim' },
                none = {},
                leftWrist = { 'forearm_l', 'hand_l' },
                rightWrist = { 'forearm_r', 'hand_r' },
            },
            Covers = {
                head = { { Lift = -0.27, Width = 0.9, Depth = 0.9, Height = 0.3 } },
                feet = { { Bone = 'SKEL_L_Foot', Lift = 0.48, Width = 0.9, Depth = 0.9, Height = 0.6 } },
                boots = { { Bone = 'SKEL_L_Foot', Lift = 0.48, Width = 0.9, Depth = 0.9, Height = 0.6 } },
            },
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
