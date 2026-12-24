--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

Enabled = true

ReserveSlots = 0

AdmitInterval = 1500

Priorities = {
    ['queue.priority.owner'] = 100,
    ['queue.priority.staff'] = 50,
    ['queue.priority.vip'] = 20,
}

PriorityIdentifiers = {}

MaxQueueLength = 0

MaxWaitMinutes = 30

Messages = {
    queued = 'Vous êtes en file d\'attente : ${position}/${total}. Ne quittez pas.',
    admitted = 'C\'est votre tour, connexion en cours...',
    full = 'Le serveur est complet. Réessayez dans quelques instants.',
}
