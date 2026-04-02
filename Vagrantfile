Vagrant.configure("2") do |config|

  config.vm.provider "virtualbox"

  #ubuntu 22.04 LTS
  config.vm.box = "ubuntu/jammy64"

  #ip address
  config.vm.network "private_network", ip: "192.168.56.10"

  #configuracion hardware
  config.vm.provider "virtualbox" do |vb|
    vb.memory = "1024"
    vb.cpus = 2
    vb.customize ["modifyvm", :id, "--graphicscontroller", "vmsvga"]
  end

  #configuracion Puppet
  config.vm.provision "puppet" do |puppet|
    puppet.manifests_path = "manifests"
    puppet.manifest_file  = "site.pp"
  end 

end
