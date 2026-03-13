'use strict';

const groupService = require('../services/GroupService');
const { apiResponse, asyncHandler } = require('../utils/helpers');

const createGroup = asyncHandler(async (req, res) => {
    const group = await groupService.createGroup(req.userId, {
        group_name: req.body.group_name,
        description: req.body.description,
        profile_picture: req.body.profile_picture,
        is_public: req.body.is_public,
    }, req.body.member_ids || []);
    return apiResponse(res, 201, group, 'Group created');
});

const getGroup = asyncHandler(async (req, res) => {
    const group = await groupService.getGroup(req.params.id, req.userId);
    return apiResponse(res, 200, group);
});

const updateGroup = asyncHandler(async (req, res) => {
    const group = await groupService.updateGroup(req.params.id, req.userId, req.body);
    return apiResponse(res, 200, group, 'Group updated');
});

const addMembers = asyncHandler(async (req, res) => {
    const group = await groupService.addMembers(req.params.id, req.userId, req.body.user_ids);
    return apiResponse(res, 200, group, 'Members added');
});

const removeMember = asyncHandler(async (req, res) => {
    const group = await groupService.removeMember(req.params.id, req.userId, req.params.userId);
    return apiResponse(res, 200, group, 'Member removed');
});

const leaveGroup = asyncHandler(async (req, res) => {
    await groupService.leaveGroup(req.params.id, req.userId);
    return apiResponse(res, 200, null, 'Left group');
});

const promoteAdmin = asyncHandler(async (req, res) => {
    const group = await groupService.promoteToAdmin(req.params.id, req.userId, req.body.user_id);
    return apiResponse(res, 200, group, 'Member promoted to admin');
});

const demoteAdmin = asyncHandler(async (req, res) => {
    const group = await groupService.demoteAdmin(req.params.id, req.userId, req.body.user_id);
    return apiResponse(res, 200, group, 'Admin demoted to member');
});

const getUserGroups = asyncHandler(async (req, res) => {
    const groups = await groupService.getUserGroups(req.userId);
    return apiResponse(res, 200, groups);
});

const getGroupMembers = asyncHandler(async (req, res) => {
    const members = await groupService.getGroupMembers(req.params.id, req.userId);
    return apiResponse(res, 200, members);
});

module.exports = {
    createGroup,
    getGroup,
    updateGroup,
    addMembers,
    removeMember,
    leaveGroup,
    promoteAdmin,
    demoteAdmin,
    getUserGroups,
    getGroupMembers,
};
