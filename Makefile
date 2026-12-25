chicken-n-egg:
	@echo "dealing with annoying chicken and egg problems"
	@echo "Running first-server-node.sh for the first server node"

INSTALL_DIR ?= $(HOME)/.local/bin

.PHONY: install-script

install-script:
	install -D -m 755 "./scripts/switch-dns.sh" "$(INSTALL_DIR)/switch-dns.sh" && echo "installed $(INSTALL_DIR)/switch-dns.sh"
