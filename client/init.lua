if not lib.checkDependency('ox_lib', '3.30.0', true) then return end

require('client.set').sweep()
require 'client.photos'
require 'client.studio'
require 'client.drag'
require 'client.menu'
