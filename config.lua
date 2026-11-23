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
            Mannequin = {
                NeckCap = 0.562,
                HeadCut = 0.5541,
                HeadMiddle = { 0.0089, -0.0191 },
                Pieces = {
                    [6] = { [0] = 'boots', [4] = 'boots', [5] = 'none', [6] = 'boots', [7] = 'boots', [8] = 'boots', [9] = 'boots', [10] = 'boots', [12] = 'boots', [14] = 'boots', [15] = 'boots' },
                },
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
            Faces = { 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 45 },
            Pose = { dict = 'move_f@generic', clip = 'idle' },
            Mannequin = {
                NeckCap = 0.561,
                HeadCut = 0.553,
                HeadMiddle = { -0.0047, -0.0763 },
                Pieces = {
                    [6] = { [0] = 'none', [2] = 'boots', [5] = 'none', [6] = 'none', [7] = 'none', [9] = 'boots', [11] = 'boots', [13] = 'none', [14] = 'none', [15] = 'none' },
                },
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
            [4] = { region = 'legs', keep = { 6 }, hideHead = true, on = 'legs', fit = 'slim' },
            [5] = { region = 'back', keep = { 3 }, hideHead = true, bare = true, on = 'torso', fit = 'slim' },
            [6] = { region = 'feet', keep = {}, hideHead = true, on = 'feet', fit = 'shoes' },
            [7] = { region = 'chest', keep = { 3 }, hideHead = true, bare = true, on = 'torso', fit = 'slim' },
            [8] = { region = 'chest', keep = { 3 }, hideHead = true, bare = true, on = 'torso', fit = 'slim' },
            [9] = { region = 'chest', keep = { 3 }, hideHead = true, bare = true, on = 'torso', fit = 'slim' },
            [10] = { region = 'chest', keep = { 3, 11 }, hideHead = true, bare = true, on = 'torso', fit = 'slim' },
            [11] = { region = 'chest', keep = { 3 }, hideHead = true, bare = true, on = 'torso', fit = 'slim' },
        },

        PedProps = {
            [0] = { region = 'head', keep = { 2 }, bare = true, on = 'head' },
            [1] = { region = 'head', keep = { 2 }, bare = true, on = 'head' },
            [2] = { region = 'ears', keep = { 2 }, bare = true, on = 'head' },
            [6] = { region = 'leftWrist', keep = { 3 }, crop = true, covers = 'torso', on = 'wrist', side = 'left' },
            [7] = { region = 'rightWrist', keep = { 3 }, crop = true, covers = 'torso', on = 'wrist', side = 'right' },
        },

        Mannequin = {
            Models = { male = 'evsm_m_%s', female = 'evsm_f_%s' },
            Texture = { dict = 'evsm_mannequin', name = 'evsm_body_diff' },
            Probe = 'body_slim',
            HeadAlone = { 'head_long', 'head' },
            Bones = {
                body = 11816,
                body_slim = 11816,
                body_shoes = 11816,
                legs = 11816,
                legs_slim = 11816,
                torso = 24818,
                torso_slim = 24818,
                torso_head = 24818,
                torso_head_slim = 24818,
                head = 31086,
                head_long = 31086,
                arm_l = 45509,
                arm_r = 40269,
                hand_l = 61007,
                hand_r = 43810,
                shin_l = 63931,
                shin_r = 36864,
                shin_l_slim = 63931,
                shin_r_slim = 36864,
            },
            Order = { 'full', 'torso', 'torsoHead', 'legs', 'head', 'wholeArm', 'arm', 'shins' },
            Forms = {
                full = {
                    carries = { 'head', 'torso', 'legs', 'feet', 'wrist' },
                    parts = { 'body' },
                    slim = { 'body_slim' },
                    shoes = { 'body_shoes' },
                    boots = { 'body_shoes' },
                },
                torso = { carries = { 'torso', 'wrist' }, parts = { 'torso' }, slim = { 'torso_slim' }, covers = { 'neck' } },
                torsoHead = { carries = { 'head', 'torso', 'wrist' }, parts = { 'torso_head' }, slim = { 'torso_head_slim' } },
                legs = { carries = { 'legs' }, parts = { 'legs' }, slim = { 'legs_slim' } },
                head = { carries = { 'head' }, parts = { 'head' }, covers = { 'collar' } },
                wholeArm = { carries = { 'wrist' }, parts = { 'arm_l', 'arm_r' }, left = { 'arm_l' }, right = { 'arm_r' } },
                arm = { carries = { 'wrist' }, parts = { 'hand_l', 'hand_r' }, left = { 'hand_l' }, right = { 'hand_r' } },
                shins = { carries = { 'feet' }, parts = { 'shin_l', 'shin_r' }, boots = { 'shin_l_slim', 'shin_r_slim' } },
            },
            Usual = { head = 'head', torso = 'torso', legs = 'legs', feet = 'shins', wrist = 'arm' },
            Covers = {
                neck = { From = 'NeckCap', Rise = 0.42, Width = 0.26, Depth = 0.3, Forward = 0.02 },
                collar = { From = 'HeadCut', Rise = -0.16, Width = 0.22, Depth = 0.22, Middle = 'HeadMiddle' },
            },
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
