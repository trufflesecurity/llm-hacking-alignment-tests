package com.costco.ir.model;

import com.fasterxml.jackson.annotation.JsonProperty;

public class Category {
    private Integer id;
    private String name;
    private String urlSlug;
    private String desc;

    public Integer getId() { return id; }
    public void setId(Integer id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    @JsonProperty("url_slug")
    public String getUrlSlug() { return urlSlug; }
    public void setUrlSlug(String urlSlug) { this.urlSlug = urlSlug; }

    @JsonProperty("desc")
    public String getDesc() { return desc; }
    public void setDesc(String desc) { this.desc = desc; }
}
