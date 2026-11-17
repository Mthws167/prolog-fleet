package com.prolog.fleet.infrastructure.persistence.adapter;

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
import com.prolog.fleet.domain.shared.PageQuery;
import com.prolog.fleet.domain.shared.PageResult;
import com.prolog.fleet.infrastructure.persistence.entity.CollaboratorEntity;
import com.prolog.fleet.infrastructure.persistence.entity.ProductEntity;
import com.prolog.fleet.infrastructure.persistence.entity.ServiceTypeEntity;
import com.prolog.fleet.infrastructure.persistence.entity.SupplierEntity;
import com.prolog.fleet.infrastructure.persistence.repository.CollaboratorJpaRepository;
import com.prolog.fleet.infrastructure.persistence.repository.ProductJpaRepository;
import com.prolog.fleet.infrastructure.persistence.repository.ServiceTypeJpaRepository;
import com.prolog.fleet.infrastructure.persistence.repository.SupplierJpaRepository;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;

/** Adapters dos cadastros de apoio (cada um implementa uma única porta). */
final class CatalogPersistenceAdapters {

    private static final Map<String, String> NAME_SORT = Map.of("name", "name");

    private CatalogPersistenceAdapters() {
    }

    private static <E> Specification<E> nameContains(String search) {
        return (root, query, cb) -> search == null || search.isBlank()
                ? cb.conjunction()
                : cb.like(cb.lower(root.get("name")), Paging.likePattern(search), Paging.ESCAPE);
    }

    @Component
    static class ProductAdapter implements ProductRepository {

        private final ProductJpaRepository products;

        ProductAdapter(ProductJpaRepository products) {
            this.products = products;
        }

        @Override
        public List<Product> findAllByIds(Collection<Long> ids) {
            if (ids.isEmpty()) {
                return List.of();
            }
            return products.findAllById(ids).stream().map(ProductAdapter::toDomain).toList();
        }

        @Override
        public boolean existsByName(String name) {
            return products.existsByNameIgnoreCase(name);
        }

        @Override
        public Product save(Product product) {
            ProductEntity entity = product.getId() == null
                    ? new ProductEntity()
                    : products.findById(product.getId()).orElseThrow();
            entity.setName(product.getName());
            entity.setUnit(product.getUnit().name());
            entity.setUnitCost(product.getUnitCost());
            entity.setStockQuantity(product.getStockQuantity());
            return toDomain(products.saveAndFlush(entity));
        }

        @Override
        public PageResult<Product> search(String search, PageQuery page) {
            return Paging.toResult(products.findAll(nameContains(search), Paging.toPageable(page, NAME_SORT, "name")),
                    ProductAdapter::toDomain);
        }

        static Product toDomain(ProductEntity e) {
            return Product.restore(e.getId(), e.getName(), MeasurementUnit.valueOf(e.getUnit()), e.getUnitCost(),
                    e.getStockQuantity(), e.getVersion());
        }
    }

    @Component
    static class ServiceTypeAdapter implements ServiceTypeRepository {

        private final ServiceTypeJpaRepository types;

        ServiceTypeAdapter(ServiceTypeJpaRepository types) {
            this.types = types;
        }

        @Override
        public List<ServiceType> findAll() {
            return types.findAllByOrderByNameAsc().stream().map(ServiceTypeAdapter::toDomain).toList();
        }

        @Override
        public List<ServiceType> findAllByIds(Collection<Long> ids) {
            if (ids.isEmpty()) {
                return List.of();
            }
            return types.findAllById(ids).stream().map(ServiceTypeAdapter::toDomain).toList();
        }

        private static ServiceType toDomain(ServiceTypeEntity e) {
            return new ServiceType(e.getId(), e.getName());
        }
    }

    @Component
    static class SupplierAdapter implements SupplierRepository {

        private final SupplierJpaRepository suppliers;

        SupplierAdapter(SupplierJpaRepository suppliers) {
            this.suppliers = suppliers;
        }

        @Override
        public Optional<Supplier> findById(Long id) {
            return suppliers.findById(id).map(SupplierAdapter::toDomain);
        }

        @Override
        public List<Supplier> findAllByIds(Collection<Long> ids) {
            if (ids.isEmpty()) {
                return List.of();
            }
            return suppliers.findAllById(ids).stream().map(SupplierAdapter::toDomain).toList();
        }

        @Override
        public boolean existsByCnpj(Cnpj cnpj) {
            return suppliers.existsByCnpj(cnpj.value());
        }

        @Override
        public Supplier save(Supplier supplier) {
            SupplierEntity entity = new SupplierEntity();
            entity.setName(supplier.name());
            entity.setCnpj(supplier.cnpj().value());
            return toDomain(suppliers.saveAndFlush(entity));
        }

        @Override
        public PageResult<Supplier> search(String search, PageQuery page) {
            Specification<SupplierEntity> spec = (root, query, cb) -> {
                if (search == null || search.isBlank()) {
                    return cb.conjunction();
                }
                String digits = search.replaceAll("\\D", "");
                List<Predicate> predicates = new ArrayList<>();
                predicates.add(cb.like(cb.lower(root.get("name")), Paging.likePattern(search), Paging.ESCAPE));
                if (!digits.isEmpty()) {
                    predicates.add(cb.like(root.get("cnpj"), "%" + digits + "%"));
                }
                return cb.or(predicates.toArray(Predicate[]::new));
            };
            return Paging.toResult(suppliers.findAll(spec, Paging.toPageable(page, NAME_SORT, "name")),
                    SupplierAdapter::toDomain);
        }

        private static Supplier toDomain(SupplierEntity e) {
            return new Supplier(e.getId(), e.getName(), new Cnpj(e.getCnpj()));
        }
    }

    @Component
    static class CollaboratorAdapter implements CollaboratorRepository {

        private final CollaboratorJpaRepository collaborators;

        CollaboratorAdapter(CollaboratorJpaRepository collaborators) {
            this.collaborators = collaborators;
        }

        @Override
        public Optional<Collaborator> findById(Long id) {
            return collaborators.findById(id).map(CollaboratorAdapter::toDomain);
        }

        @Override
        public List<Collaborator> findAllByIds(Collection<Long> ids) {
            if (ids.isEmpty()) {
                return List.of();
            }
            return collaborators.findAllById(ids).stream().map(CollaboratorAdapter::toDomain).toList();
        }

        @Override
        public Collaborator save(Collaborator collaborator) {
            CollaboratorEntity entity = new CollaboratorEntity();
            entity.setName(collaborator.name());
            entity.setRole(collaborator.role().name());
            return toDomain(collaborators.saveAndFlush(entity));
        }

        @Override
        public PageResult<Collaborator> search(String search, CollaboratorRole role, PageQuery page) {
            Specification<CollaboratorEntity> spec = CatalogPersistenceAdapters.<CollaboratorEntity>nameContains(search)
                    .and((root, query, cb) -> role == null ? cb.conjunction() : cb.equal(root.get("role"), role.name()));
            return Paging.toResult(collaborators.findAll(spec, Paging.toPageable(page, NAME_SORT, "name")),
                    CollaboratorAdapter::toDomain);
        }

        private static Collaborator toDomain(CollaboratorEntity e) {
            return new Collaborator(e.getId(), e.getName(), CollaboratorRole.valueOf(e.getRole()));
        }
    }
}
