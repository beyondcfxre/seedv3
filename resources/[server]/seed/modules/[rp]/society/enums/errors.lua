--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('society')

local MANAGE_ERRORS = {
    UNKNOWN = 0,
    SOCIETY_NOT_FOUND = 1,
    MEMBER_NOT_FOUND = 2,
    GRADE_NOT_FOUND = 3,
    MISSING_PERMISSION = 4,
    ALREADY_MEMBER = 5,
    ALREADY_GRADE = 6,
    NOT_MEMBER = 7,
    INVALID_GRADE_NAME = 8,
    INVALID_GRADE_SALARY = 9,
    INVALID_GRADE_PERMISSIONS = 10,
    INVALID_GRADE_POSITION = 11,
    GRADES_LOCKED = 12,
    GRADE_NOT_DELETABLE = 13,
    GRADE_NOT_MOVABLE = 14,
    GRADE_PERMISSIONS_LOCKED = 15,
    INVALID_GRADE_SERVICEZONE = 16,
}

m.Errors = {
    [MANAGE_ERRORS.UNKNOWN] = 'society_error_unknown',
    [MANAGE_ERRORS.SOCIETY_NOT_FOUND] = 'society_not_found',
    [MANAGE_ERRORS.MEMBER_NOT_FOUND] = 'society_error_member_not_found',
    [MANAGE_ERRORS.GRADE_NOT_FOUND] = 'society_error_grade_not_found',
    [MANAGE_ERRORS.MISSING_PERMISSION] = 'society_error_missing_permission',
    [MANAGE_ERRORS.ALREADY_MEMBER] = 'society_error_already_member',
    [MANAGE_ERRORS.ALREADY_GRADE] = 'society_error_already_grade',
    [MANAGE_ERRORS.NOT_MEMBER] = 'society_error_not_member',
    [MANAGE_ERRORS.INVALID_GRADE_NAME] = 'society_error_invalid_grade_name',
    [MANAGE_ERRORS.INVALID_GRADE_SALARY] = 'society_error_invalid_grade_salary',
    [MANAGE_ERRORS.INVALID_GRADE_PERMISSIONS] = 'society_error_invalid_grade_permissions',
    [MANAGE_ERRORS.INVALID_GRADE_POSITION] = 'society_error_invalid_grade_position',
    [MANAGE_ERRORS.GRADES_LOCKED] = 'society_error_grades_locked',
    [MANAGE_ERRORS.GRADE_NOT_DELETABLE] = 'society_error_grade_not_deletable',
    [MANAGE_ERRORS.GRADE_NOT_MOVABLE] = 'society_error_grade_not_movable',
    [MANAGE_ERRORS.GRADE_PERMISSIONS_LOCKED] = 'society_error_grade_permissions_locked',
    [MANAGE_ERRORS.INVALID_GRADE_SERVICEZONE] = 'society_error_invalid_grade_servicezone'
}

m.MANAGE_ERRORS = MANAGE_ERRORS