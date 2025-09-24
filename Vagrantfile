# -*- mode: ruby -*-
# vi: set ft=ruby :

Vagrant.configure("2") do |config|
  config.vm.box = "debian/bookworm64"

  # Monitor VM
  config.vm.define "monitor" do |m|
    m.vm.hostname = "monitor.mediaschool.local"
    m.vm.network "private_network", ip: "192.168.100.10"
    m.vm.network "forwarded_port", guest: 22, host: 2223, id: "ssh"
    m.vm.provider "virtualbox" do |vb|
      vb.memory = 2048
      vb.cpus = 2
      vb.name = "monitor"
    end
    m.vm.provision "shell", path: "provision/monitor.sh"
  end

  # Node1 VM
  config.vm.define "node1" do |n|
    n.vm.hostname = "node1.mediaschool.local"
    n.vm.network "private_network", ip: "192.168.100.11"
    n.vm.network "forwarded_port", guest: 22, host: 2224, id: "ssh"
    n.vm.provider "virtualbox" do |vb|
      vb.memory = 1024
      vb.cpus = 1
      vb.name = "node1"
    end
    n.vm.provision "shell", path: "provision/node1.sh"
  end

  # Shared folder for configs
  config.vm.synced_folder ".", "/vagrant", disabled: false
end
