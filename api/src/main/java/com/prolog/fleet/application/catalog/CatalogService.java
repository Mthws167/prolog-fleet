package com.prolog.fleet.application.catalog;

import com.prolog.fleet.domain.catalog.Cnpj;
import com.prolog.fleet.domain.catalog.Collaborator;
import com.prolog.fleet.domain.catalog.CollaboratorRepository;
import com.prolog.fleet.domain.catalog.CollaboratorRole;
import com.prolog.fleet.domain.catalog.MeasurementUnit;
import com.prolog.fleet.domain.catalog.Product;
import com.prolog.fleet.domain.catalog.ProductRepository;
import com.prolog.fleet.domain.catalog.ServiceType;
import com.prolog.fleet.domain.catalog.ServiceTypeRepository;
import com.prolog.fleet.domain.catalog.Supplier;
import com.prolog.fleet.domain.catalog.SupplierRepository;
import com.prolog.fleet.domain.shared.ConflictException;
import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;

/** Cadastros de apoio à OS: produtos do estoque, tipos de serviço, fornecedores e colaboradores. */
@Service
public class CatalogService {

    private final ProductRepository products;
    private final ServiceTypeRepository serviceTypes;
    private final SupplierRepository suppliers;
    private final CollaboratorRepository collaborators;

    public CatalogService(ProductRepository products, ServiceTypeRepository serviceTypes,
                          SupplierRepository suppliers, CollaboratorRepository collaborators) {
        this.products = products;
        this.serviceTypes = serviceTypes;
        this.suppliers = suppliers;
        this.collaborators = collaborators;
    }

    @Transactional(readOnly = true)
    public PageResult<Product> searchProducts(String search, PageQuery page) {
        return products.search(search, page);
    }

    @Transactional
    public Product createProduct(String name, MeasurementUnit unit, BigDecimal unitCost, BigDecimal stockQuantity) {
        Product product = Product.create(name, unit, unitCost, stockQuantity);
        if (products.existsByName(product.getName())) {
            throw new ConflictException("PRODUCT_ALREADY_EXISTS", "Já existe um produto com esse nome");
        }
        return products.save(product);
    }

    @Transactional(readOnly = true)
    public List<ServiceType> listServiceTypes() {
        return serviceTypes.findAll();
    }

    @Transactional(readOnly = true)
    public PageResult<Supplier> searchSuppliers(String search, PageQuery page) {
        return suppliers.search(search, page);
    }

    @Transactional
    public Supplier createSupplier(String name, String cnpj) {
        Supplier supplier = Supplier.create(name, new Cnpj(cnpj));
        if (suppliers.existsByCnpj(supplier.cnpj())) {
            throw new ConflictException("CNPJ_ALREADY_EXISTS", "Já existe um fornecedor com esse CNPJ");
        }
        return suppliers.save(supplier);
    }

    @Transactional(readOnly = true)
    public PageResult<Collaborator> searchCollaborators(String search, CollaboratorRole role, PageQuery page) {
        return collaborators.search(search, role, page);
    }

    @Transactional
    public Collaborator createCollaborator(String name, CollaboratorRole role) {
        return collaborators.save(Collaborator.create(name, role));
    }
}
